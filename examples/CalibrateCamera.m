
% This is a minimal script to test Pupil Centric camera calibration
% functions and pipeline. 

% Inputs: 
%           Path to Lytro (F01 or B01) decoded dataset: *.mat
%           Checkerboard details
%           Desired camera and distortion model
%           tested...
%           '2DRadTanCen','
%           
% Outputs: 
%           Checkerboard corner features; per image and all features: *.mat 
%           Calibration parameter file: CalInfo.json

clc; clearvars; close all
%% User input
CameraSerial = 'B5143104560';
Dataset = 'B01_16mm';
CameraModel = 'PupilCentric';
CalibrationName = 'Cal_PC_4D';
DistortionModel = '4DComplex';
ExpectedCheckerSize = [12,7];
ExpectedCheckerSpacing_m = [20,20]*1e-3;
ForceRedo = true;
%% Concatenate file paths - standard file system
CurrPath = pwd;
UserPath = fullfile(CurrPath,'data');%'/Users/dougpalmer/Documents/DevFolder/LFdata/';
DecodePath = fullfile(UserPath,'Images','Decoded',Dataset);
CalibrationPath = fullfile(UserPath,'Images',CalibrationName,Dataset);

CalFileOptions.WorkingPath = CalibrationPath;
%% Setup calibration model and distortion options PC-4D
CalOptions = [];
CalOptions.LensletBorderSize = 2;  % todo: uniform, disc-based
CalOptions.OptMaxIterations = 50; % for fast check
CalOptions.Fn_PerObsError = 'ObsError_PtRay_Normalized';
CalOptions.ForceRedoInit = true;
CalOptions.OptTolX =  1e-5;
CalOptions.ExpectedCheckerSize = ExpectedCheckerSize;
CalOptions.ExpectedCheckerSpacing_m = ExpectedCheckerSpacing_m;
CalOptions = PCSetupCalModel( CameraModel, DistortionModel, CalOptions );
%% Calibrate camera using PC-4D models
LFUtilCalFeatureBased( DecodePath, CalOptions, CalFileOptions );
fprintf('\n CalibrateCamera.m finished \n')