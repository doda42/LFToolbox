
% This is a minimal script to test Pupil Centric camera calibration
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
CurrPath = pwd;
UserPath = fullfile(CurrPath,'data');
RawPath = fullfile(UserPath,'Images','RAW',Dataset);
DecodePath = fullfile(UserPath,'Images','Decoded',Dataset);
CalibrationPath = fullfile(UserPath,'Images','Cal_PC_4D',Dataset);

%% Setup calibration model and distortion options PC-4D
% Perform hand-eye calibration and return residual
PoseFileName = 'CalPoses.json';
CalFileName = 'CalInfo.json';
CalVisFileName = 'CalVisOptions.json';

CalVisOptions.CalFile = fullfile( CalibrationPath, CalFileName);
CalVisOptions.PoseFile = fullfile( RawPath, PoseFileName);
CalVisOptions.jsonPath = fullfile( CalibrationPath, CalFileName );
CalVisOptions.outputPath = CalibrationPath;
   
% If known, use initial estimate of End Effector to Target pose
% For 20mm target
CalVisOptions.H_et = rotz(((pi)/4) - deg2rad(1.1806));
CalVisOptions.H_et(1:3,4) = [-0.12089,-0.046088,0.052]';
 
% For 9mm target
% InitRobotToTarget = rotz(((pi)/4) - deg2rad(2.0926));
% InitRobotToTarget(1:3,4) = [-0.056308,-0.010883,0.048]';

% If End Effector to Target Pose is unknown
% ExpectedCheckerSize = [12,7];
% ExpectedCheckerSpacing_m = [20,20]*1e-3;
% InitRobotToTarget = rotz(pi/4);
% InitRobotToTarget(1:2,4) = -ExpectedCheckerSpacing_m .* (ExpectedCheckerSize+1)/2;	

%% Choose and run visualisation tasks {'VCam','STError','Pose','Phase', 'PCcam','ReProj'}
CalVisOptions.visTasks = {'STError','Pose','Phase', 'PCcam','ReProj'};
CalVisOptions = LFUtilCalVisualisation(  CalVisOptions );
fprintf('\n VisualiseCamera.m finished \n')
