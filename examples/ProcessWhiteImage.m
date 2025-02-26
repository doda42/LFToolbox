
% This is a minimal script to test Pupil Centric whiteimage processing
% functions and pipeline. 

% Inputs: Lytro white image (F01 or B01) MOD_00XX.RAW and metadata file MOD_00XX.TXT
% Outputs: Lenslet grid decode parameters as MOD_00XX.grid.json

% User options:
%       XPmethod : Exit pupil finding algorithm,
%                 'dualGradient','singleGradient','metadata'

clc; clearvars; close all
%% User inputs
CameraSerial = 'B5143104560';
XPmethod = 'singleGradient';
ForceRedo = true;
%% Concatenate file paths - standard file system
CurrPath = pwd;
UserPath = fullfile(CurrPath,'data');%'/Users/dougpalmer/Documents/DevFolder/LFdata/';
WhiteImagesInPath = fullfile(UserPath,'Cameras',CameraSerial,'WhiteImages/');
%% Set basic defaults
FileOptions = LFDefaultField( 'FileOptions', 'WhiteMetadataFilenamePattern', 'MOD_*.TXT' );
FileOptions = LFDefaultField( 'FileOptions', 'ForceRedo', ForceRedo );
FileOptions = LFDefaultField( 'FileOptions', 'WhiteRawDataFnameExtension', '.RAW' );

GridModelOptions = LFDefaultField( 'GridModelOptions', 'Fn_GridFitter', 'LFBuildProjLensletGridModel' ); 
GridModelOptions = LFDefaultField( 'GridModelOptions', 'Fn_GridBuilder', 'LFBuildProjHexGrid' ); 
GridModelOptions = LFDefaultField( 'GridModelOptions', 'XPmethod', XPmethod );

%% Process all camera white images in folder
LFUtilProcessWhiteImages(WhiteImagesInPath,FileOptions,GridModelOptions);
fprintf('ProcessWhiteImage.m finished \n')