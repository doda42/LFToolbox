
% This is a minimal script to test Pupil Centric decoding
% functions and pipeline. 

% Inputs: 
%           Path to Lytro (F01 or B01) dataset: *.LFR
%           Path to processed white image database         
% Outputs: 
%           Decoded 4D image and metadata as MATLAB .mat data file
%           Decoded 2D image thumbnail as .jpg

clc; clearvars; close all
%% User input
CameraSerial = 'B5143104560';
Dataset = 'B01_16mm';
ForceRedo = true;
%% Concatenate file paths - standard file system
CurrPath = pwd;
UserPath = fullfile(CurrPath,'data');%'/Users/dougpalmer/Documents/DevFolder/LFdata/';
WhiteImagesInPath = fullfile(UserPath,'Cameras',CameraSerial,'WhiteImages/');
RawPath = fullfile(UserPath,'Images','RAW',Dataset);
DecodePath = fullfile(UserPath,'Images','Decoded',Dataset);
%% Set basic default options
DecodeOptions = [];
DecodeOptions.Fn_Decode = 'LFDecodeLensletImageProj';
DecodeOptions = LFDefaultField('DecodeOptions', 'WhiteImageDatabasePath', WhiteImagesInPath);

FileOptions = [];
FileOptions.OutputPrecision = 'uint8';
FileOptions.SaveWeight = true;
FileOptions.ForceRedo = ForceRedo;
FileOptions.OutputFormat = 'mat'; 
FileOptions.OutputPath = DecodePath;
%% Decode all Raw images in folder
LFUtilDecodeLytroFolder( RawPath, FileOptions, DecodeOptions );
fprintf('\n DecodeRawImage.m finished \n')