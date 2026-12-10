% LFCalRectifyLF - rectify a light field using a calibrated camera model, called as part of LFUtilDecodeLytroFolder
%
% Usage:
%     [LF, RectOptions] = LFCalRectifyLF( LF, CalInfo, RectOptions )
%     [LF, RectOptions] = LFCalRectifyLF( LF, CalInfo )
%
% This function is called by LFUtilDecodeLytroFolder to rectify a light field. It follows the
% rectification procedure described in:
%
% D. G. Dansereau, O. Pizarro, and S. B. Williams, "Decoding, calibration and rectification for
% lenslet-based plenoptic cameras," in Computer Vision and Pattern Recognition (CVPR), IEEE
% Conference on. IEEE, Jun 2013.
%
% Minor differences from the paper: light field indices [i,j,k,l] are 1-based in this
% implementation, and not 0-based as described in the paper.
%
% Note that a calibration should only be applied to a light field decoded using the same lenslet
% grid model. This is because the lenslet grid model forms an implicit part of the calibration,
% and changing it will invalidate the calibration.
% 
% LFCalDispRectIntrinsics is useful for visualizing the sampling pattern associated with a requested 
% rectified camera model.
%
% Inputs:
%
%         LF : The light field to rectify; should be floating point
%
%     CalInfo struct contains a calibrated camera model, see LFUtilCalLensletCam:
%                  .CameraModel : the calibrated camera model
%                   .CalOptions : calibration options, including the camera model's functions
%                                 Fn_ObsToRay, Fn_RayToObs and Fn_DefaultRectCamera
%
%    [optional] RectOptions struct (all fields are optional) :
%                        .Precision : 'single' or 'double'
%                      .MaxUBlkSize : number of u samples rectified at a time, default 32
%             .Fn_DefaultRectCamera : function building the default rectified camera, default from
%                                     CalInfo.CalOptions
%        .NInverse_Distortion_Iters : iterations used to invert the distortion model, for
%                                     distortion models that iterate; default from the calibration
%                  .RectCameraModel : Requests a specific camera model for the rectified light field,
%                                     a model of the calibrated type without distortion; for the
%                                     HDirect, ThinLens and PupilCentric models its intrinsics are
%                                     RectCameraModel.EstCamIntrinsicsH. By default it is built from
%                                     the calibration by Fn_DefaultRectCamera, but this can in some
%                                     instances yield poor results: excessive black space at the
%                                     edges of the light field sample space, or excessive loss of
%                                     scene content off the edges of the space. This parameter
%                                     allows you to fine-tune the rectified intrinsics.
%               .RectCamIntrinsicsH : v0.5 form of RectCameraModel.EstCamIntrinsicsH, accepted with a
%                                     warning
%
% Outputs :
%
%     LF : The rectified light field
%     RectOptions : The rectification options as applied, including any default values employed.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFCalDispRectIntrinsics, LFUtilCalLensletCam, LFUtilDecodeLytroFolder, LFUtilProcessWhiteImages

% Copyright (c) 2013-2020 Donald G. Dansereau
% 2026: rectified camera set up by LFRectCameraSetup; v0.5 RectCamIntrinsicsH accepted

function [LF, RectOptions] = LFCalRectifyLF( LF, CalInfo, RectOptions )

%---Defaults---
RectOptions = LFDefaultField( 'RectOptions', 'Precision', 'single' );
RectOptions = LFDefaultField( 'RectOptions', 'MaxUBlkSize', 32 );
LFSize = size(LF);
[RectOptions, CalInfo] = LFRectCameraSetup( LFSize, CalInfo, RectOptions );

%---Build interpolation indices---
fprintf('Generating interpolation indices...\n');
NChans = LFSize(5);
LF = cast(LF, RectOptions.Precision);

%---chop up the LF along u---
fprintf('Interpolating...');
UBlkSize = RectOptions.MaxUBlkSize;
LFOut = LF;
t_in=cast(1:LFSize(1), RectOptions.Precision);
s_in=cast(1:LFSize(2), RectOptions.Precision);
v_in=cast(1:LFSize(3), RectOptions.Precision);

for( UStart = 1:UBlkSize:LFSize(4) )
    UStop = UStart + UBlkSize - 1;
    UStop = min(UStop, LFSize(4));
	
    u_in = cast(UStart:UStop, RectOptions.Precision);
    [tt,ss,vv,uu] = ndgrid(t_in,s_in,v_in,u_in);
    
    % InterpIdx initially holds the index of the desired ray, and is evolved through the application
    % of the inverse distortion model to eventually hold the continuous-domain index of the undistorted
    % ray, and passed to the interpolation step.
    InterpIdx = [ss(:)'; tt(:)'; uu(:)'; vv(:)'; ones(size(ss(:)'))];
    DestSize = size(tt);
    clear tt ss vv uu

	%---Convert the index of the desired ray to a ray representation using the desired camera's model---
	Ray = feval(CalInfo.CalOptions.Fn_ObsToRay, InterpIdx, RectOptions.RectCameraModel, CalInfo.CalOptions );
	
	%---Now find the actual observation that corresponds to the desired ray---
	% todo[optimization]: The variable InterpIdx could be precomputed and saved with the calibration
	InterpIdx = feval( CalInfo.CalOptions.Fn_RayToObs, Ray, CalInfo.CameraModel, CalInfo.CalOptions );
	InterpIdx = InterpIdx(1:4,:); % drop homogeneous coordinates
    
    for( ColChan = 1:NChans )
        % todo[optimization]: use a weighted interpolation scheme to exploit the weight channel
		% todo[optimization]: use faster griddedInterpolant
        InterpSlice = interpn(squeeze(LF(:,:,:,:,ColChan)), InterpIdx(2,:),InterpIdx(1,:), InterpIdx(4,:),InterpIdx(3,:), 'linear');
        InterpSlice = reshape(InterpSlice, DestSize);
        LFOut(:,:,:,UStart:UStop,ColChan) = InterpSlice;
    end
    
    fprintf('.')
end
LF = LFOut;
clear LFOut;

%---Clip interpolation result, which sometimes rings slightly out of range---
LF(isnan(LF)) = 0;
LF = max(0, min(1, LF));

fprintf('\nDone\n');

end

