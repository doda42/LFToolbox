
% This is a minimal script to test Pupil Centric image rectification
% functions and pipeline. 

% Inputs: 
%           Path to Lytro (F01 or B01) decoded dataset: *.mat
%           Checkerboard details
%           Desired camera and distortion model
% Outputs: 
%           Checkerboard corner features; per image and all features: *.mat 
%           Calibration parameter file: CalInfo.json

clc; clearvars; close all
%% User input
CameraSerial = 'B5143104560';
Dataset = 'B01_16mm';
CameraModel = 'PupilCentric';
DistortionModel = '4DComplex';
ForceRedo = true;
%% Concatenate file paths - standard file system
UserPath = fullfile(pwd,'data');
WhiteImagesInPath = fullfile(UserPath,'Cameras',CameraSerial,'WhiteImages/');
RawPath = fullfile(UserPath,'Images','RAW',Dataset);
DecodePath = fullfile(UserPath,'Images','Decoded',Dataset);
CalibrationPath = fullfile(UserPath,'Images','Cal_PC_4D',Dataset);
RectifiedPath =  fullfile(UserPath,'Images','Rectified',Dataset);
CalFileOptions.WorkingPath = CalibrationPath;

%% Setup calibration model and distortion options PC-4D
% CalOptions = [];
% CalOptions.LensletBorderSize = 2;  % todo: uniform, disc-based
% CalOptions.OptMaxIterations = 100; % for fast check
% CalOptions.Fn_PerObsError = 'ObsError_PtRay_Normalized';
% CalOptions.ForceRedoInit = false;
% CalOptions.OptTolX =  1e-5;
% CalOptions.ExpectedCheckerSize = ExpectedCheckerSize;
% CalOptions.ExpectedCheckerSpacing_m = ExpectedCheckerSpacing_m;
% CalOptions = PCSetupCalModel( CameraModel, DistortionModel, CalOptions );


%%
RectOptions = [];
RectOptions.Fn_DefaultRectCamera = 'PC_DefaultRectCamera';
RectOptions.CalibrationDatabasePath = CalibrationPath;
LFUtilProcessCalibrations(CalibrationPath);

DecodeOptions = LFDefaultField('DecodeOptions', 'WhiteImageDatabasePath', WhiteImagesInPath);
DecodeOptions.Fn_Decode = 'LFDecodeLensletImageProj';
DecodeOptions.OptionalTasks = 'ModRectify';

FileOptions = [];
FileOptions.OutputPrecision = 'uint8';
FileOptions.SaveWeight = true;
FileOptions.ForceRedo = ForceRedo;
FileOptions.OutputFormat = 'mat'; 
FileOptions.OutputPath = RectifiedPath;
%% Calibrate camera using PC-4D models
LFUtilDecodeLytroFolder( RawPath, FileOptions, DecodeOptions, RectOptions );
fprintf('\n CalibrateCamera.m finished \n')