% TL_CalInit - initialise a calibration with the ThinLens camera model, called by LFUtilCalLensletCam
%
% Usage:
%     CalOptions = TL_CalInit( FileOptions, CalOptions )
%
% Calibration init hook for the ThinLens camera model, set up by LFSetupCalModel as
% CalOptions.Fn_CalInit. Works from the feature observations collected by LFCalCollectFeatures.
% Estimates the initial poses with LFCalInitPoses, initialises the physical camera parameters from
% the camera's metadata (pixel and lenslet pitch, microlens array to sensor distance and focal
% length), with no distortion, and saves them with the pose estimates as the starting point for
% LFCalRefine.
%
% If the calibration file already exists, nothing is done unless CalOptions.ForceRedoInit is set.
%
% Inputs:
%
%     FileOptions : struct controlling file locations
%       .WorkingPath : folder holding the collected feature observations; the calibration file is
%                      saved here
%
%     CalOptions : struct controlling calibration parameters
%              .CalTarget : 3D positions of the checkerboard corners, from LFCalTargetChecker
%      .LensletBorderSize : number of pixels to skip around the edges of lenslets
%               .FileList : feature observation files, as set by LFCalCollectFeatures
%   [optional] .AllFeatsFname : name of the collected feature observations, default 'AllFeats.mat'
%    [optional] .CalInfoFname : name of the calibration file to write, default 'CalInfo.json'
%   [optional] .ForceRedoInit : overwrite an existing calibration file, default false
%
% Outputs :
%
%     CalOptions struct as applied, including any default values as set up by the function.
%
%     The calibration file holds the initial CameraModel, EstCamPosesV, CalOptions, LFMetadata and
%     CamInfo.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFUtilCalLensletCam, LFSetupCalModel, LFCalInitPoses, HD_CalInit, PC_CalInit, LFCalRefine

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% 2026: pose initialisation moved to LFCalInitPoses, shared with PC_CalInit; help header

function CalOptions = TL_CalInit( FileOptions, CalOptions )

CalOptions = LFDefaultField( 'CalOptions', 'AllFeatsFname', 'AllFeats.mat' );

%---Defaults---
CalOptions = LFDefaultField( 'CalOptions', 'CalInfoFname', 'CalInfo.json' );
CalOptions = LFDefaultField( 'CalOptions', 'ForceRedoInit', false );

%---Start by checking if this step has already been completed---
fprintf('\n===Initializing calibration process===\n');
CalInfoSaveFname = fullfile(FileOptions.WorkingPath, CalOptions.CalInfoFname);
if( ~CalOptions.ForceRedoInit && exist(CalInfoSaveFname, 'file') )
    fprintf(' ---File %s exists, already initialized, skipping---\n', CalInfoSaveFname);
    return;
end

[EstCamPosesV, FocInit, BaselineApprox, LFSize, LFMetadata, CamInfo] = LFCalInitPoses( FileOptions, CalOptions );

%---Estimate full intrinsic matrix---
ST_IJ_SlopeApprox = mean(BaselineApprox) ./ (LFSize(2:-1:1)-1);
UV_KL_SlopeApprox = 1./FocInit';

EstCamIntrinsicsH = eye(5);
EstCamIntrinsicsH(1,1) = ST_IJ_SlopeApprox(1);
EstCamIntrinsicsH(2,2) = ST_IJ_SlopeApprox(2);
EstCamIntrinsicsH(3,3) = UV_KL_SlopeApprox(1);
EstCamIntrinsicsH(4,4) = UV_KL_SlopeApprox(2);

% Force central ray as s,t,u,v = 0, note all indices start at 1, not 0
EstCamIntrinsicsH = LFRecenterIntrinsics( EstCamIntrinsicsH, LFSize );

fprintf('\nInitializing estimate of camera intrinsics to: \n');
disp(EstCamIntrinsicsH);

%--Todo!---  % remove unnecessary stuff above...
PhysicalParams.Fsx = 1/LFMetadata.LFMetadata.devices.sensor.pixelPitch;
PhysicalParams.Fsy = PhysicalParams.Fsx;
PhysicalParams.Fux = 1/LFMetadata.LFMetadata.devices.mla.lensPitch;
PhysicalParams.Fuy = PhysicalParams.Fux;% / (sqrt(3)/2); % todo !?
PhysicalParams.csx = (LFSize(2) - 1)/2 + 1;
PhysicalParams.csy = (LFSize(1) - 1)/2 + 1;
PhysicalParams.cux = (LFSize(4) - 1)/2 + 1;
PhysicalParams.cuy = (LFSize(3) - 1)/2 + 1;
PhysicalParams.du = LFMetadata.LFMetadata.devices.mla.sensorOffset.z;
PhysicalParams.fMx = LFMetadata.LFMetadata.devices.lens.focalLength;
PhysicalParams.fMy = PhysicalParams.fMx;
PhysicalParams.dM = PhysicalParams.fMx;

PhysicalParams.LFSize = LFSize;
PhysicalParams.ResampRate = LFMetadata.DecodeOptions.OutputScale;
% todo : check resamprate is correctly reflecting the dehexing

%---

%---Start with no distortion estimate---
CameraModel.PhysicalParams = PhysicalParams;
CameraModel.Distortion = [];

%---Save the results---
TimeStamp = datestr(now,'ddmmmyyyy_HHMMSS');
GeneratedByInfo = struct('mfilename', mfilename, 'time', TimeStamp, 'VersionStr', LFToolboxVersion);

fprintf('Saving to %s...\n', CalInfoSaveFname);
LFWriteMetadata(CalInfoSaveFname, LFVar2Struct(GeneratedByInfo, CameraModel, EstCamPosesV, CalOptions, LFMetadata, CamInfo ));

fprintf(' ---Calibration initialization done---\n');
