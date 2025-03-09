
% This is a minimal script to test Pupil Centric camera calibration
% visualisation functions and pipeline. 

% Inputs: 
%           Path to Calibration metadata: CalInfo.json
%           For 'Pose' visualisation option only:
%            - Path to 6-DOF robot poses: CalPoses.json
% Outputs: 
%           Output file: CalVisOptions.json
%           Plots:
%               'Pose' - Pose estimates and error statistics
%               'STError' - Calibration RMSE (s,t) distribution
%               'Phase' - Estimated camera sampling in (s,u) and (t,v)
%                           epipolar slices.
%               'PCcam' - Estimated Pupil Centric optical configuration and
%                           sampling ray trace (2D)
%               'Reproj' - Reprojection error over rectification undistortion iterations. 

clc; clearvars; close all
%% User input
CameraSerial = 'B5143104560';
CalibrationName = 'Cal_PC_4D';
Dataset = 'B01_16mm';
ForceRedo = true;
%% Concatenate file paths - standard file system
CurrPath = pwd;
UserPath = fullfile(CurrPath,'data');
RawPath = fullfile(UserPath,'Images','RAW', Dataset);
DecodePath = fullfile(UserPath,'Images','Decoded', Dataset);
CalibrationPath = fullfile(UserPath,'Images', CalibrationName, Dataset);

%% Setup calibration model and distortion options PC-4D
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

%% Choose and run visualisation tasks {'STError','Pose','Phase', 'PCcam','ReProj'}
CalVisOptions.visTasks = {'STError','Pose','Phase', 'PCcam','ReProj'};
CalVisOptions = LFUtilCalVisualisation( CalVisOptions );
fprintf('\n VisualiseCamera.m finished \n')
