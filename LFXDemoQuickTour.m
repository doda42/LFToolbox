% LFXDemoQuickTour - quick tour of the toolbox: decode the sample light fields and view one
%
% Usage:
%     LFXDemoQuickTour
%
% Run from the top level of the LFToolbox v0.5 sample pack, which holds the folders Images and
% Cameras. Processes the white images, decodes the sample images with and without colour
% correction, and displays a decoded light field interactively.
%
% Experimental, not well tested, feedback welcome.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFUtilProcessWhiteImages, LFUtilDecodeLytroFolder, LFDispMousePan

% Copyright (c) 2013-2020 Donald G. Dansereau

fprintf('Be sure to "cd" into the top level of the samples folder before running this\n');
fprintf('Trying "ls", this should show the folders "Images" and "Cameras"\n\n');

ls

% decode the white images
LFUtilProcessWhiteImages;

% use the decoded white images to decode the lytro images
LFUtilDecodeLytroFolder;

% redo the image decode with colour correction
DecodeOptions.OptionalTasks = 'ColourCorrect';
LFUtilDecodeLytroFolder([], [], DecodeOptions);

% load a newly decoded light field
load(fullfile('Images','F01','IMG_0002__Decoded.mat'), 'LF');

% display it interactively
LFDispMousePan(LF);