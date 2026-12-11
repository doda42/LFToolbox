% LFCalFindInputImages - locate decoded light fields for calibration and check their camera settings
%
% Usage:
%     [FileList, BasePath, BaseFnamePattern, CalOptions, CamInfo] = ...
%         LFCalFindInputImages( InputPath, CalOptions )
%
% Called by LFCalFind2DFeats. Searches InputPath recursively for decoded light fields matching
% CalOptions.LFFnamePattern, then reads each one's metadata and checks that serial number, zoom
% step and focus step agree across the set. Files that differ from the most common settings are
% listed with a warning; they are not removed.
%
% Inputs:
%
%     InputPath : folder containing the decoded checkerboard light fields
%
%     CalOptions : struct of calibration options, all fields are optional
%         .LFFnamePattern : filename pattern or cell array of patterns, %s standing for the base
%                           filename; default {'%s__Decoded.mat', '%s__Decoded.eslf.png'}
%
% Outputs:
%
%     FileList : light field filenames found, relative to BasePath
%     BasePath : path the filenames are relative to
%     BaseFnamePattern : regular expressions extracting the base filename, one per LFFnamePattern
%     CalOptions : with defaults applied
%     CamInfo : the most common settings across the files, with fields .CamSerial, .CamModel,
%               .FocusStep and .ZoomStep
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFCalFind2DFeats, LFUtilCalLensletCam, LFFindFilesRecursive

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% 2026: help header

function [FileList, BasePath, BaseFnamePattern, CalOptions, CamInfo] = ...
	LFCalFindInputImages( InputPath, CalOptions )

%---Defaults---
CalOptions = LFDefaultField( 'CalOptions', 'LFFnamePattern',  ...
	{'%s__Decoded.mat','%s__Decoded.eslf.png'} );

if( ~iscell(CalOptions.LFFnamePattern) )
	if( isstring(CalOptions.LFFnamePattern) )
		CalOptions.LFFnamePattern = cellstr(CalOptions.LFFnamePattern);
	else
		CalOptions.LFFnamePattern = {CalOptions.LFFnamePattern};
	end
end

%---Build a regular expression for stripping the base filename out of the full raw filename---
BaseFnamePattern = regexp(CalOptions.LFFnamePattern, '%s', 'split');
for( iPat = 1:length(BaseFnamePattern) )
	CurPat = BaseFnamePattern{iPat};
	CurPat = cell2mat({CurPat{1}, '(.*)', CurPat{2}});
	BaseFnamePattern{iPat} = CurPat;
	WildcardLFFnamePattern{iPat} = sprintf(CalOptions.LFFnamePattern{iPat}, '*');
end

%---Crawl folder structure locating raw lenslet images---
fprintf('\n===Locating light fields in %s===\n', InputPath);
[FileList, BasePath] = LFFindFilesRecursive( InputPath, WildcardLFFnamePattern );
if( isempty(FileList) )
	error(['No files found... are you running from the correct folder?\n'...
		'       Current folder: %s\n'], pwd);
end
fprintf('Found :\n');
disp(FileList)

%---Check zoom / focus and serial number settings across light fields---
fprintf('Checking zoom / focus / serial number across all files...\n');
for( iFile = 1:length(FileList) )
	CurFname = FileList{iFile};
	if( strfind( CurFname, '.eslf' ) )
		MetadataFname = [CurFname,'.json'];
		MetadataFname = fullfile(BasePath, MetadataFname);
		AllMetadata = LFReadMetadata( MetadataFname );
		LFMetadata = AllMetadata.LFMetadata;
	elseif( strfind( CurFname, '.mat' ) )
		load(fullfile(BasePath, CurFname), 'LFMetadata');
	else
		error('unknown file format\n');
	end
	
	CamSettings(iFile).Fname = CurFname;
	CamSettings(iFile).ZoomStep = LFMetadata.devices.lens.zoomStep;
	CamSettings(iFile).FocusStep = LFMetadata.devices.lens.focusStep;
	CamSettings(iFile).CamSerial = LFMetadata.SerialData.camera.serialNumber;
end

% Find the most frequent serial number
[UniqueSerials,~,SerialIdx]=unique({CamSettings.CamSerial});
NumSerials = size(UniqueSerials,2);
MostFreqSerialIdx = median(SerialIdx);
CamInfo.CamSerial = UniqueSerials{MostFreqSerialIdx};
CamInfo.CamModel = LFMetadata.camera.model;

% Finding the most frequent zoom / focus is easier
CamInfo.FocusStep = median([CamSettings.FocusStep]);
CamInfo.ZoomStep = median([CamSettings.ZoomStep]);
fprintf( 'Serial: %s, ZoomStep: %d, FocusStep: %d\n', CamInfo.CamSerial, CamInfo.ZoomStep, CamInfo.FocusStep );
InvalidIdx = find( ...
	([CamSettings.ZoomStep] ~= CamInfo.ZoomStep) | ...
	([CamSettings.FocusStep] ~= CamInfo.FocusStep) | ...
	(SerialIdx ~= MostFreqSerialIdx)' );

if( ~isempty(InvalidIdx) )
	warning('Some files mismatch');
	for( iInvalid = InvalidIdx )
		fprintf('Serial: %s, ZoomStep: %d, FocusStep: %d -- %s\n', CamSettings(iInvalid).CamSerial, CamSettings(iInvalid).ZoomStep, CamSettings(iInvalid).FocusStep, CamSettings(iInvalid).Fname);
	end
	fprintf('For significant deviations, it is recommended that these files be removed and the program restarted.');
else
	fprintf('...all files match\n');
end