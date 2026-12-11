% LFCalRefine - refine calibration by minimizing point/ray reprojection error, called by LFUtilCalLensletCam
%
% Usage:
%     CalOptions = LFCalRefine( FileOptions, CalOptions )
%
% This function is called by LFUtilCalLensletCam, once per refinement pass, to refine the camera
% model and pose estimates through optimization. It minimizes the distance between the rays
% corresponding to the observed checkerboard corners and the corners' positions, following:
%
% D. G. Dansereau, O. Pizarro, and S. B. Williams, "Decoding, calibration and rectification for
% lenslet-based plenoptic cameras," in Computer Vision and Pattern Recognition (CVPR), IEEE
% Conference on. IEEE, Jun 2013.
%
% The camera model is set by the CalOptions.Fn_* fields, see LFSetupCalModel. The model's
% Fn_OptParamsInit chooses which parameters are optimized in each pass; for example ThinLens and
% HDirect leave out distortion in the first pass. Only complete checkerboards are used, and
% observations within LensletBorderSize pixels of the lenslet edges are skipped. The light field
% indices [i,j,k,l] are 1-based in this implementation, and not 0-based as described in the paper.
%
% Inputs:
%
%   FileOptions : struct with file options
%       .WorkingPath : folder holding the collected feature observations and the current
%                      calibration estimate, as written by LFCalCollectFeatures and the camera
%                      model's Fn_CalInit; the refined calibration is saved here
%
%   CalOptions : struct controlling calibration parameters
%                   .Iteration : number of the current refinement pass, starting at 1, set by
%                                LFUtilCalLensletCam and passed to the model's Fn_OptParamsInit
%               .AllFeatsFname : name of the file of collected feature observations
%                .CalInfoFname : name of the calibration file, read as the starting estimate and
%                                overwritten with the result
%                   .CalTarget : 3D positions of the checkerboard corners, from LFCalTargetChecker
%         .ExpectedCheckerSize : number of checkerboard corners; edge corners are not recognized,
%                                so a standard 8x8-square chess board yields 7x7 corners
%           .LensletBorderSize : number of pixels to skip around the edges of lenslets
%                       .Fn_* : the camera model's functions, see LFSetupCalModel
%        [optional]   .OptTolX : determines when the optimization terminates: when the estimated
%                                parameter values change by less than this amount. See the Matlab
%                                documentation on lsqnonlin, option `TolX'. Default 5e-5; 0 means
%                                the optimization never terminates on this criterion.
%      [optional]   .OptTolFun : similar to OptTolX, for the error value; lsqnonlin's `TolFun'.
%                                Default 0, never terminating on this criterion.
%  [optional] .OptMaxIterations : most optimizer iterations per pass, default 50
%   [optional] .Fn_PerObsError : function giving the error of each observation: 'ObsError_PtRay',
%                                the distance in metres from each corner to its ray, or the default
%                                'ObsError_PtRay_Normalized', that distance divided by the corner's
%                                depth, i.e. as if the corner were 1 m from the camera
%
% Outputs :
%
%     CalOptions struct maintains the fields of the input CalOptions, and adds the fields:
%
%                    .LFSize : size of the light field, in samples
%            .IJVecToOptOver : which samples in i and j were included in the optimization
%                    .NPoses : number of poses in the dataset
%     .DistortionParamsToOpt : which distortion parameters were optimized in this pass
%       .PreviousCameraModel : the camera model before this pass
%
%     plus any fields set by the model's Fn_OptParamsInit, e.g. .IntrinsicsToOpt for HDirect.
%
%     The calibration file is rewritten with the refined CameraModel and EstCamPosesV, the
%     CalOptions, and ReprojectionError, which holds the SSE and RMSE of the per-observation errors
%     given by Fn_PerObsError.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also:  LFUtilCalLensletCam, LFSetupCalModel, LFCalFind2DFeats, LFCalCollectFeatures

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% 2026: help header updated for the camera model hooks; error units printed to match Fn_PerObsError

function CalOptions = LFCalRefine( FileOptions, CalOptions )

%---Defaults---
CalOptions = LFDefaultField( 'CalOptions', 'OptTolX', 5e-5 );
CalOptions = LFDefaultField( 'CalOptions', 'OptTolFun', 0 );
CalOptions = LFDefaultField( 'CalOptions', 'OptMaxIterations',50);
CalOptions = LFDefaultField( 'CalOptions', 'Fn_PerObsError', 'ObsError_PtRay_Normalized' );
CalOptions = LFDefaultField( 'CalOptions', 'Fn_OptParamsInit', 'HD_OptParamsInit' );
CalOptions = LFDefaultField( 'CalOptions', 'Fn_ModelToOptParams', 'HD_ModelToOptParams' );
CalOptions = LFDefaultField( 'CalOptions', 'Fn_OptParamsToModel', 'HD_OptParamsToModel' );
CalOptions = LFDefaultField( 'CalOptions', 'Fn_ObsToRay', 'HD_ObsToRay' );
CalOptions = LFDefaultField( 'CalOptions', 'Fn_RayToObs', 'HD_RayToObs' );

%---Load feature observations and previous cal state---
AllFeatsFname = fullfile(FileOptions.WorkingPath, CalOptions.AllFeatsFname);
CalInfoFname = fullfile(FileOptions.WorkingPath, CalOptions.CalInfoFname);

load(AllFeatsFname, 'AllFeatObs', 'LFSize');
[EstCamPosesV, CameraModel, LFMetadata, CamInfo] = ...
	LFStruct2Var( LFReadMetadata(CalInfoFname), 'EstCamPosesV', 'CameraModel', 'LFMetadata', 'CamInfo' );
CalOptions.LFSize = LFSize;

%---Set up optimization variables---
fprintf('\n===Calibration refinement step===\n');

CalOptions.IJVecToOptOver = CalOptions.LensletBorderSize+1:LFSize(1)-CalOptions.LensletBorderSize;
fprintf('    IJ Range: ');
disp(CalOptions.IJVecToOptOver);

[CalOptions, CameraModel] = feval( CalOptions.Fn_OptParamsInit, CameraModel, CalOptions );

CalTarget = CalOptions.CalTarget;
CalTarget = [CalTarget; ones(1,size(CalTarget,2))]; % homogeneous coord

%---Compute initial error between projected and measured feature positions---
%---Encode params and grab info required to build Jacobian sparsity matrix---
CalOptions.NPoses = size(EstCamPosesV,1);
[OptParams0, ParamsInfo, JacobSensitivity] = ...
	feval( CalOptions.Fn_ModelToOptParams, EstCamPosesV, CameraModel, CalOptions );

[ModelError0, JacobPattern] = FindError2DFeats( OptParams0, AllFeatObs, CalTarget, CalOptions, ParamsInfo, JacobSensitivity );
if( numel(ModelError0) == 0 )
	error('No valid grid points found -- possible grid parameter mismatch');
end

% The default error is the point-ray distance divided by the point's depth, so it is unitless
if( strcmp( CalOptions.Fn_PerObsError, 'ObsError_PtRay' ) )
	UnitSq = ' m^2'; Unit = ' m';
else
	UnitSq = ''; Unit = ' (distance / depth)';
end
fprintf('\n    Start SSE: %g%s, RMSE: %g%s\n', sum((ModelError0).^2), UnitSq, sqrt(mean((ModelError0).^2)), Unit);

% Set up typical values for lsqnonlin option TypicalX
ParamsTyp = OptParams0;
ParamsTyp(ParamsTyp == 0) = 1e-5; % todo[refactor]: add explicit scaling option

%---Start the optimization---
ObjectiveFunc = @(Params) FindError2DFeats(Params, AllFeatObs, CalTarget, CalOptions, ParamsInfo, JacobSensitivity );
OptimOptions = optimset('Display','iter', ...
	'TolX', CalOptions.OptTolX, ...
	'TolFun', CalOptions.OptTolFun, ...
    'MaxIter', CalOptions.OptMaxIterations,...
	'JacobPattern', JacobPattern, ...
    'TypicalX', ParamsTyp);

Bounds = reshape( ParamsInfo.Bounds, 2, [] );
[OptParams, ~, FinalDist] = lsqnonlin(ObjectiveFunc, OptParams0, Bounds(1,:), Bounds(2,:), OptimOptions);
[FinalDist, ~, SSE_ST] = ObjectiveFunc(OptParams);
SSE_ST = SSE_ST(:,:,1) ./ SSE_ST(:,:,2);

%---Decode the resulting parameters and check the final error---
[EstCamPosesV, CameraModel] = ...
	feval( CalOptions.Fn_OptParamsToModel, OptParams, CalOptions, ParamsInfo );
fprintf(' ---Finished calibration refinement---\n');

ReprojectionError = struct( 'SSE', sum(FinalDist.^2), 'RMSE', sqrt(mean(FinalDist.^2)), ...
	'SSE_ST', SSE_ST );
fprintf('\n    Start SSE: %g%s, RMSE: %g%s\n    Finish SSE: %g%s, RMSE: %g%s\n', ...
	sum((ModelError0).^2), UnitSq, sqrt(mean((ModelError0).^2)), Unit, ...
	ReprojectionError.SSE, UnitSq, ReprojectionError.RMSE, Unit );

TimeStamp = datestr(now,'ddmmmyyyy_HHMMSS');
GeneratedByInfo = struct('mfilename', mfilename, 'time', TimeStamp, 'VersionStr', LFToolboxVersion);

SaveFname = fullfile(FileOptions.WorkingPath, CalOptions.CalInfoFname);
fprintf('\nSaving to %s\n', SaveFname);

LFWriteMetadata(SaveFname, LFVar2Struct(GeneratedByInfo, CameraModel, EstCamPosesV, CalOptions, ReprojectionError, LFMetadata, CamInfo));

end

%---------------------------------------------------------------------------------------------------
function [ModelError, JacobPattern, SSE_ST] = FindError2DFeats( OptParams, AllFeatObs, CalTarget, CalOptions, ParamsInfo, JacobSensitivity )
%---Decode optim params---
[EstCamPosesV, CameraModel] = ...
	feval( CalOptions.Fn_OptParamsToModel, OptParams, CalOptions, ParamsInfo );

%---Tally up the total number of observations---
TotFeatObs = size( [AllFeatObs{:,CalOptions.IJVecToOptOver,CalOptions.IJVecToOptOver}], 2 );
CheckFeatObs = 0;

%---Preallocate JacobPattern if it's requested---
if( nargout >= 2 )
	JacobPattern = zeros(TotFeatObs, length( OptParams ));
end

%---Preallocate distances---
ModelError = zeros(1, TotFeatObs);
SSE_ST = zeros([CalOptions.LFSize(1:2),2]); % track error by s,t index

%---Compute point-plane distances---
OutputIdx = 0;
for( PoseIdx = 1:CalOptions.NPoses )
	%---Convert the pertinent camera pose to a homogeneous transform---
	CurEstCamPoseV = squeeze(EstCamPosesV(PoseIdx, :));
	CurEstCamPoseH = eye(4);
	CurEstCamPoseH(1:3,1:3) = rodrigues(CurEstCamPoseV(4:6));
	CurEstCamPoseH(1:3,4) = CurEstCamPoseV(1:3);
	
	%---Transform ideal 3D feature coords into camera's reference frame---
	CalTarget_CamFrame = CurEstCamPoseH * CalTarget; % todo[refactor]: is CurEstCamPoseH actually the inverse of cam pose?
	CalTarget_CamFrame = CalTarget_CamFrame(1:3,:); % won't be needing homogeneous points
	
	%---Iterate through the feature observations---
	for( TIdx = CalOptions.IJVecToOptOver )
		for( SIdx = CalOptions.IJVecToOptOver )
			CurFeatObs = AllFeatObs{PoseIdx, TIdx,SIdx};
			NFeatObs = size(CurFeatObs,2);
			if( NFeatObs ~= prod(CalOptions.ExpectedCheckerSize) )
				continue; % this implementation skips incomplete observations
			end
			CheckFeatObs = CheckFeatObs + NFeatObs;
			
			%---Assemble observed feature positions into complete 4D [i,j,k,l] indices---
			CurFeatObs_Idx = [CurFeatObs; ones(1, NFeatObs)];
			
			%---Find error---
			CurDist3D = feval( CalOptions.Fn_PerObsError, CurFeatObs_Idx, CameraModel, CalTarget_CamFrame, CalOptions );
			ModelError(OutputIdx + (1:NFeatObs)) = CurDist3D;

			% Keep track of squared error and number of observations for each s,t idx 
            SSE_ST(TIdx,SIdx,1) = SSE_ST(TIdx,SIdx,1) + sum(CurDist3D.^2);
			SSE_ST(TIdx,SIdx,2) = SSE_ST(TIdx,SIdx,2) + length(CurDist3D);
			
			%---Optionally compute jacobian sensitivity matrix---
			if( nargout >=2 )
				% Build the Jacobian pattern. First we enumerate those observations related to
				% the current pose, then find all parameters to which those observations are
				% sensitive. This relies on the JacobSensitivity list constructed by the
				% FlattenStruct function.
				CurObservationList = OutputIdx + (1:NFeatObs);
				CurSensitivityList = (JacobSensitivity==PoseIdx | JacobSensitivity==0);
				JacobPattern(CurObservationList, CurSensitivityList) = 1;
			end
			OutputIdx = OutputIdx + NFeatObs;
		end
	end
end

%---Check that the expected number of observations have gone by---
if( CheckFeatObs ~= TotFeatObs )
	error(['Mismatch between expected (%d) and observed (%d) number of feature observations' ...
		' -- possibly caused by a grid parameter mismatch'], TotFeatObs, CheckFeatObs);
end
end

%---------------------------------------------------------------------------------------------------
%---Find error given features, camera model, and checkerboards---
% This method projects the features out as rays, and finds the ray-to-point distance
function CurDist = ObsError_PtRay( CurFeatObs, CameraModel, CalTarget_CamFrame, CalOptions )
NFeatObs = size(CurFeatObs,2);
CurFeatObs_Ray = ...
	feval( CalOptions.Fn_ObsToRay, CurFeatObs, CameraModel, CalOptions );

%---Find 3D point-ray distance---
STPlaneIntersect = [CurFeatObs_Ray(1:2,:); zeros(1,NFeatObs)];
% Here interpret u,v as relative, at a distance of 1 m
% Thus we use a relative 2pp, with D = 1m.
RayDir = [CurFeatObs_Ray(3:4,:); ones(1,NFeatObs)];
CurDist = LFFind3DPtRayDist( STPlaneIntersect, RayDir, CalTarget_CamFrame );
end

%---------------------------------------------------------------------------------------------------
%---Find error given features, camera model, and checkerboards---
% Similar to ObsError_PtRay but normalises to the distance to each calibration point
function CurDist = ObsError_PtRay_Normalized( CurFeatObs, CameraModel, CalTarget_CamFrame, CalOptions )
CurDist = ObsError_PtRay( CurFeatObs, CameraModel, CalTarget_CamFrame, CalOptions );
CurDist = CurDist ./ CalTarget_CamFrame(3,:);
end



