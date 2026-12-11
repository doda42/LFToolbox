% LFCalCollectFeatures - gather per-image feature observations into one file, called by LFUtilCalLensletCam
%
% Usage:
%     CalOptions = LFCalCollectFeatures( FileOptions, CalOptions )
%
% Loads every feature observation file found under FileOptions.WorkingPath, as written by
% LFCalFind2DFeats, and saves the observations of all images together in
% CalOptions.AllFeatsFname, for use by the camera model's initialisation and by LFCalRefine.
% Subaperture images with no observations are left empty.
%
% Inputs:
%
%     FileOptions : struct of file options
%         .WorkingPath : folder holding the feature observation files, searched recursively; the
%                        collected file is saved here
%
%     CalOptions : struct of calibration options, all fields are optional
%         .FeatFnamePattern : pattern of the feature observation files, %s standing for the base
%                             filename; default '%s__Feat.mat', as written by LFCalFind2DFeats
%         .AllFeatsFname : name of the collected file; default 'AllFeats.mat'
%
% Outputs:
%
%     CalOptions : with defaults applied, and the fields
%         .FileList : feature observation files found, in the order they were collected
%         .ValidSubimageCount : number of subaperture images with observations, per file
%
%     The collected file holds AllFeatObs, an NFiles x T x S cell array of 2D feature
%     observations, together with LFSize, CalOptions, FileOptions, and LFMetadata and CamInfo
%     from the last file loaded.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFUtilCalLensletCam, LFCalFind2DFeats, LFCalRefine

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% 2026: help header; default FeatFnamePattern matches LFCalFind2DFeats

function CalOptions = LFCalCollectFeatures( FileOptions, CalOptions )

CalOptions = LFDefaultField( 'CalOptions', 'FeatFnamePattern', '%s__Feat.mat' );
CalOptions = LFDefaultField( 'CalOptions', 'AllFeatsFname', 'AllFeats.mat' );

%---Crawl folder structure locating feature observation info files---
fprintf('\n===Locating feature observation files in %s===\n', FileOptions.WorkingPath);
[CalOptions.FileList, BasePath] = LFFindFilesRecursive( FileOptions.WorkingPath, sprintf(CalOptions.FeatFnamePattern, '*') );
fprintf('Found :\n');
disp(CalOptions.FileList)

%---Load each feature observation file---

fprintf('Loading feature observations...\n');
for( iFile = 1:length(CalOptions.FileList) )
    CurFname = CalOptions.FileList{iFile};
    [~,ShortFname] = fileparts(CurFname);
    fprintf('---%s [%3d / %3d]...', ShortFname, iFile, length(CalOptions.FileList));
    
    load(fullfile(BasePath, CurFname), 'FeatObs', 'LFSize', 'LFMetadata', 'CamInfo');
    PerImageValidCount = 0;
    for( TIdx = 1:size(FeatObs,1) )
        for( SIdx = 1:size(FeatObs,2) )
            CurFeat = FeatObs{TIdx, SIdx};
            if( ~isempty(CurFeat) )
                PerImageValidCount = PerImageValidCount + 1;
                AllFeatObs{iFile, TIdx, SIdx} = CurFeat;
            end
        end
    end
    CalOptions.ValidSubimageCount(iFile) = PerImageValidCount;
    fprintf(' %d / %d valid.\n', PerImageValidCount, prod(LFSize(1:2)));
end

TimeStamp = datestr(now,'ddmmmyyyy_HHMMSS');
GeneratedByInfo = struct('mfilename', mfilename, 'time', TimeStamp, 'VersionStr', LFToolboxVersion);

SaveFname = fullfile(FileOptions.WorkingPath, CalOptions.AllFeatsFname);
fprintf('\nSaving to %s...\n', SaveFname);
save(SaveFname, 'GeneratedByInfo', 'AllFeatObs', 'LFSize', 'CalOptions', 'FileOptions', 'LFMetadata', 'CamInfo' );
