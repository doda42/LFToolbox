% LFDemoQuickTour - quick tour of the toolbox: decode the sample light fields and view one
%
% Usage:
%     LFDemoQuickTour
%
% Run from the top level of the LFToolbox v0.5 sample pack, which holds the folders Images and
% Cameras. Processes the white images and the sample calibration, decodes the sample images, then
% adds colour correction and rectification, and displays a decoded light field interactively. The
% sample calibration covers the F01 camera only, so the Illum images are colour corrected but not
% rectified, with a warning. LFDemoDepth follows on from this tour.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFUtilProcessWhiteImages, LFUtilProcessCalibrations, LFUtilDecodeLytroFolder,
% LFDispMousePan, LFDemoDepth

% Copyright (c) 2013-2020 Donald G. Dansereau
% 2026: also processes the sample calibration and rectifies

fprintf('Be sure to "cd" into the top level of the samples folder before running this\n');
fprintf('Trying "ls", this should show the folders "Images" and "Cameras"\n\n');

ls

% decode the white images
LFUtilProcessWhiteImages;

% build the calibration database, used to find a calibration for each image
LFUtilProcessCalibrations;

% use the decoded white images to decode the lytro images
LFUtilDecodeLytroFolder;

% add colour correction and rectification: the decoded light fields are reused, only the new tasks
% are applied
DecodeOptions.OptionalTasks = {'ColourCorrect', 'Rectify'};
LFUtilDecodeLytroFolder([], [], DecodeOptions);

% load a newly decoded light field
load(fullfile('Images','F01','IMG_0002__Decoded.mat'), 'LF');

% display it interactively
LFDispMousePan(LF);