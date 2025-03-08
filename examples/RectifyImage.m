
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
CalibrationName = 'Cal_PC_4D';
ForceRedo = true;
%% Concatenate file paths - standard file system
UserPath = fullfile(pwd,'data');
WhiteImagesInPath = fullfile(UserPath,'Cameras',CameraSerial,'WhiteImages/');
RawPath = fullfile(UserPath,'Images','RAW',Dataset);
DecodePath = fullfile(UserPath,'Images','Decoded',Dataset);
CalibrationPath = fullfile(UserPath,'Images', CalibrationName,Dataset);
RectifiedPath =  fullfile(UserPath,'Images','Rectified',CalibrationName,Dataset);
CalFileOptions.WorkingPath = CalibrationPath;

%% Set up rectification options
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
fprintf('\n RectifyImage.m finished \n')