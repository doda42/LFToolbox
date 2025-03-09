
% This is a minimal script to test Pupil Centric camera calibration
% functions and pipeline. 

% Inputs: 
%           Path to Lytro (F01 or B01) decoded dataset: *.mat
%           Checkerboard details
%           Desired camera and distortion model
%           Available camera models:
%               'PupilCentric'
%           Available distortion models:
%               '2DRad','2DRadTanCen','4DComplex'
%           
% Outputs: 
%           Checkerboard corner features; per image and all features: *.mat 
%           Calibration parameter file: CalInfo.json

clc; clearvars; close all
%% User input
CameraSerial = 'B5143104560';
Dataset = 'B01_16mm';
% Output name
CalibrationName = 'Cal_PC_2DR';
% Camera and distortion models
CameraModel = 'PupilCentric';
DistortionModel = '2DRadCen';
% Target specification
ExpectedCheckerSize = [12,7];
ExpectedCheckerSpacing_m = [20,20]*1e-3;
ForceRedo = true;
%% Concatenate file paths - standard file system
CurrPath = pwd;
UserPath = fullfile(CurrPath,'data');
DecodePath = fullfile(UserPath,'Images','Decoded',Dataset);
CalibrationPath = fullfile(UserPath,'Images',CalibrationName,Dataset);

%% Setup calibration model and distortion options PC-4D
FileOptions = [];
FileOptions.WorkingPath = CalibrationPath;
CalOptions = [];
CalOptions.LensletBorderSize = 2;  
CalOptions.OptMaxIterations = 50; 
CalOptions.Fn_PerObsError = 'ObsError_PtRay_Normalized';
CalOptions.ForceRedoInit = true;
CalOptions.OptTolX =  1e-5;
CalOptions.ExpectedCheckerSize = ExpectedCheckerSize;
CalOptions.ExpectedCheckerSpacing_m = ExpectedCheckerSpacing_m;
CalOptions = PCSetupCalModel( CameraModel, DistortionModel, CalOptions );
%% Calibrate camera using PC-4D models
LFUtilCalFeatureBased( DecodePath, CalOptions, FileOptions );
fprintf('\n CalibrateCamera.m finished \n')