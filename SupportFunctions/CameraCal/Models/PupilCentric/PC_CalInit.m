% PC_CalInit - initialise a pupil-centric calibration, called by LFUtilCalLensletCam
%
% Usage:
%     CalOptions = PC_CalInit( FileOptions, CalOptions )
%
% Calibration init hook for the PupilCentric camera model, set up by LFSetupCalModel. Estimates the
% initial poses with LFCalInitPoses, initialises the physical camera parameters from the camera's
% metadata and the exit pupil estimate made during white image processing, and saves the result as
% the starting point for LFCalRefine.
%
% The white images must have been processed with GridModelOptions.Fn_GridFitter =
% 'LFBuildProjLensletGridModel', and the light fields decoded with DecodeOptions.Fn_Decode =
% 'LFDecodeLensletImageProj'.
%
% Inputs:
%     FileOptions.WorkingPath : folder holding the feature observations, as for TL_CalInit
%     CalOptions : as for TL_CalInit; .CalInfoFname, .ForceRedoInit, .AllFeatsFname are optional
%
% Outputs:
%     CalOptions struct as applied, including any default values set up by the function.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFUtilCalLensletCam, LFSetupCalModel, LFCalInitPoses, TL_CalInit, LFCalRefine

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer
% 2026: shared pose initialisation (LFCalInitPoses); clear error without an exit pupil estimate

function CalOptions = PC_CalInit( FileOptions, CalOptions )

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

[EstCamPosesV, ~, ~, LFSize, LFMetadata, CamInfo] = LFCalInitPoses( FileOptions, CalOptions );

%---Physical parameters from the metadata---
PhysicalParams.Fsx = 1/LFMetadata.LFMetadata.devices.sensor.pixelPitch;
PhysicalParams.Fsy = PhysicalParams.Fsx;
PhysicalParams.Fux = 1/LFMetadata.LFMetadata.devices.mla.lensPitch;
PhysicalParams.Fuy = PhysicalParams.Fux / (sqrt(3)/2);  % hexagonal lenslet rows, compact dehex in LFDecodeLensletImageProj
PhysicalParams.Csx = (LFSize(2) - 1)/2 + 1;
PhysicalParams.Csy = (LFSize(1) - 1)/2 + 1;
PhysicalParams.Cux = (LFSize(4) - 1)/2 + 1;
PhysicalParams.Cuy = (LFSize(3) - 1)/2 + 1;

% todo: Du from the metadata differs from the white image's estimate
PhysicalParams.Du = LFMetadata.LFMetadata.devices.mla.sensorOffset.z;

% todo: better initial estimate of the main lens
PhysicalParams.Fm = LFMetadata.LFMetadata.devices.lens.focalLength;
PhysicalParams.Dm = PhysicalParams.Fm * 1.1;

%---Exit pupil, from white image processing---
if( ~all( isfield( LFMetadata.LensletGridModel, {'XPzMeta', 'XPgradH', 'XPgradV'} ) ) )
    error( ['PC_CalInit: the lenslet grid model has no exit pupil estimate. The PupilCentric model needs white images ', ...
        'processed with GridModelOptions.Fn_GridFitter = ''LFBuildProjLensletGridModel'' and light fields decoded with ', ...
        'DecodeOptions.Fn_Decode = ''LFDecodeLensletImageProj''.'] );
end
PhysicalParams.XPz = LFMetadata.LensletGridModel.XPzMeta;
PhysicalParams.XPgradH = LFMetadata.LensletGridModel.XPgradH;
PhysicalParams.XPgradV = LFMetadata.LensletGridModel.XPgradV;
PhysicalParams.LFSize = LFSize;

% LFDecodeLensletImageProj's sampling is built into Fuy above, so no further resampling correction
PhysicalParams.ResampRate = [1,1,1,1];

fprintf('Init back focal length est (m): %.3f\n', PhysicalParams.Dm);

%---Start with no distortion estimate---
CameraModel.PhysicalParams = PhysicalParams;
CameraModel.Distortion = [];

%---Save the results---
TimeStamp = datestr(now,'ddmmmyyyy_HHMMSS');
GeneratedByInfo = struct('mfilename', mfilename, 'time', TimeStamp, 'VersionStr', LFToolboxVersion);

fprintf('Saving to %s...\n', CalInfoSaveFname);
LFWriteMetadata(CalInfoSaveFname, LFVar2Struct(GeneratedByInfo, CameraModel, EstCamPosesV, CalOptions, LFMetadata, CamInfo ));

fprintf(' ---Calibration initialization done---\n');
