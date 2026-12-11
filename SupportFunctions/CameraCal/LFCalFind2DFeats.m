% LFCalFind2DFeats - locate checkerboard corners in decoded light fields, called by LFUtilCalLensletCam
%
% Usage:
%     CalOptions = LFCalFind2DFeats( InputImagePath )
%     CalOptions = LFCalFind2DFeats( InputImagePath, [CalOptions], [FileOptions] )
%
% This function is called by LFUtilCalLensletCam to identify the checkerboard corners in every
% subaperture image of a set of decoded checkerboard light fields. Only complete checkerboards with
% the expected number of corners are kept, and subaperture images darker than MinSubimageWeight
% are skipped. Corners of square checkerboards are put in a consistent order by
% LFCheckerFixOrient.
%
% Inputs:
%
%     InputImagePath : Path to folder containing decoded checkerboard images.
%
%     [optional] CalOptions : struct controlling calibration parameters, all fields are optional
%         .ExpectedCheckerSize : number of corners in each direction; edge corners are not
%                                counted, so a standard 8x8-square chess board yields 7x7 corners
%            .FeatFnamePattern : pattern for building output feature files; %s is used as a
%                                placeholder for the base filename; default '%s__Feat.mat'
%              .LFFnamePattern : filename pattern for locating input light fields, see
%                                LFCalFindInputImages
%           .MinSubimageWeight : subaperture images whose mean weight is below this fraction of
%                                full scale are skipped; default 0.2
%            .Fn_FeatureFinder : corner detector, default 'detectCheckerboardPoints'; another
%                                function must take a grayscale image and return the corners
%                                and the board size, as detectCheckerboardPoints does
%        .ForceRedoFeatFinding : forces the function to run, overwriting existing results
%                 .ShowDisplay : enables display, allowing visual verification of results;
%                                default true
%
%    [optional] FileOptions : struct controlling file naming and saving
%              .WorkingPath : By default files are saved alongside input files; specifying an output
%                             path will mirror the folder structure of the input, and save generated
%                             files in that structure, leaving the input untouched
%
% Outputs :
%
%     CalOptions struct as applied, including any default values as set up by the function
%
%     Feature files are the key outputs of this function -- one file is generated for each input
%     file, holding FeatObs, a T x S cell array of [i;j;k;l] corner observations, empty for
%     subaperture images without a complete checkerboard.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also:  LFUtilCalLensletCam, LFCalFindInputImages, LFCalCollectFeatures, LFCalRefine

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% 2026: complete checkerboards only, as in v0.5; boards with NaN (undetected) corners rejected;
% help header

function CalOptions = LFCalFind2DFeats( InputImagePath, CalOptions, FileOptions )

%---Defaults---
FileOptions = LFDefaultField( 'FileOptions', 'WorkingPath', InputImagePath );

CalOptions = LFDefaultField( 'CalOptions', 'ForceRedoFeatFinding', false );
CalOptions = LFDefaultField( 'CalOptions', 'FeatFnamePattern', '%s__Feat.mat' );
CalOptions = LFDefaultField( 'CalOptions', 'ShowDisplay', true );
CalOptions = LFDefaultField( 'CalOptions', 'MinSubimageWeight', 0.2 ); % for fast rejection of dark frames

CalOptions = LFDefaultField( 'CalOptions', 'Fn_FeatureFinder', 'detectCheckerboardPoints' );

%---Make sure dest exists---
warning('off','MATLAB:MKDIR:DirectoryExists');
mkdir( FileOptions.WorkingPath );

%---Tagged onto all saved files---
TimeStamp = datestr(now,'ddmmmyyyy_HHMMSS');
GeneratedByInfo = struct('mfilename', mfilename, 'time', TimeStamp, 'VersionStr', LFToolboxVersion);

%---Find input files---
[FileList, BasePath, BaseFnamePattern, CalOptions, CamInfo] = LFCalFindInputImages( InputImagePath, CalOptions );

%---enable warning to display it once; gets disabled after first call to detectCheckerboardPoints--
warning('on','vision:calibrate:boardShouldBeAsymmetric');
fprintf('Skipping subimages with mean weight below MinSubimageWeight %g\n', CalOptions.MinSubimageWeight);

%---clear display---
FirstRun = true;

%---Process each folder---
SkippedFileCount = 0;
ProcessedFileCount = 0;
TotFileTime = 0;
%---Process each file---
for( iFile = 1:length(FileList) )
	FeatObs = {};
	
	CurFname = FileList{iFile};
	CurFname = fullfile(BasePath, CurFname);
	
	%---Build the base filename---
	CurBaseFname = regexp(CurFname, BaseFnamePattern, 'tokens');
	CurBaseFname = [CurBaseFname{:}]; % only one will match
	CurBaseFname = CurBaseFname{1}{1};
	[~,ShortFname] = fileparts(CurBaseFname);
	fprintf(' --- %s [%d / %d]', ShortFname, iFile, length(FileList));
	
	%---Check for already-processed file---
	SaveFname = sprintf(CalOptions.FeatFnamePattern, ShortFname);
	SaveFname = fullfile( FileOptions.WorkingPath, SaveFname );
	if( ~CalOptions.ForceRedoFeatFinding )
		if( exist(SaveFname, 'file') )
			fprintf( ' already done, skipping\n' );
			SkippedFileCount = SkippedFileCount + 1;
			continue;
		end
	end
	ProcessedFileCount = ProcessedFileCount + 1;
	fprintf('\n');
	
	%---Load the LF---
	tic  % track time
	
	[LF, LFMetadata] = LFRead( CurFname );
	LFSize = size(LF);
	
	fprintf('Processing all subimages');
	for( TIdx = 1:LFSize(1) )
		fprintf('.');
		for( SIdx = 1:LFSize(2) )
			% todo[optimization]: once a good set of corners is found, tracking them through s,u
			% and t,v would be significantly faster than independently recomputing the corners
			% for all u,v slices
			CurW = squeeze(LF(TIdx, SIdx, :,:, 4));
			CurW = mean(CurW(:));
			
			if( CurW < CalOptions.MinSubimageWeight * intmax(class(LF)) )
				CurChecker = [];
			else
				CurImg = squeeze(LF(TIdx, SIdx, :,:, 1:3));
				CurImg = rgb2gray(CurImg);
				
				if( strcmp( CalOptions.Fn_FeatureFinder, 'detectCheckerboardPoints' ) )
					% Complete boards only, as in v0.5: partial detections mark missing corners NaN
					[CurChecker, CheckBoardSize] = detectCheckerboardPoints( CurImg, 'PartialDetections', false );
				else
					[CurChecker, CheckBoardSize] = feval( CalOptions.Fn_FeatureFinder, CurImg );
				end
				
				warning('off','vision:calibrate:boardShouldBeAsymmetric');  % display once (at most)
				CurValid = (prod(CheckBoardSize-1) == prod(CalOptions.ExpectedCheckerSize));
				CurValid = CurValid && ~any( isnan( CurChecker(:) ) );  % reject incomplete boards from any finder
				CurChecker = CurChecker';
				
				% todo: error message / display for checker size mismatch

				%---For valid poses (having expected corner count) fix orientation---
				% Matlab's detectCheckerboardPoints sometimes expresses the grid in different orders, especially for
				% symmetric checkerbords.
				if( ~CurValid )
					CurChecker = [];
				else
					%--- reorient to expected ---
					CurChecker = LFCheckerFixOrient( CurChecker, CalOptions );
				end
				
				%---build complete i,j,k,l observations---
                NFeatObs = size(CurChecker,2);
                CurChecker = [repmat([SIdx;TIdx], 1, NFeatObs); CurChecker];
			end
			
			FeatObs{TIdx,SIdx} = CurChecker;
		end
		
		%---Display results---
		if( CalOptions.ShowDisplay )
			NImages = LFSize(2);
			NCols = ceil(sqrt(NImages));
			NRows = ceil(NImages / NCols);
			CurSlice = squeeze(LF(TIdx, :, :,:, 2));  % green channel as approx to grayscale
			CurSlice = permute(CurSlice,[2,3,1]);
			
			LFFigure(1);
			if( FirstRun )
				clf
				h = montage( CurSlice, 'Size', [NRows, NCols] );
				FirstRun = false;
			else
				hold off
				h = montage( CurSlice, 'Size', [NRows, NCols], 'Parent', gca );
			end
			title(sprintf('%s  t: %d, s: 1-%d', ShortFname, TIdx, LFSize(2)), 'Interpreter', 'none');
			Scaling = size(h.CData) ./ (LFSize(3:4) .* [NRows, NCols]);
			hold on;
			for( SIdx = 1:LFSize(2) )
				CurFeat = FeatObs{TIdx,SIdx};
				if( numel(CurFeat) > 0 )
					cx = CurFeat(3,:);
					cy = CurFeat(4,:);
					
					CurCol = mod( SIdx-1, NCols );
					CurRow = floor( (SIdx-1) / NCols );
					cx = cx + CurCol * LFSize(4);
					cy = cy + CurRow * LFSize(3);
					cx = cx .* Scaling(2);
					cy = cy .* Scaling(1);
					plot(cx,cy,'r.', 'markersize',15);
					plot(cx(1),cy(1),'g.', 'markersize',20);
					plot(cx(2),cy(2),'c.', 'markersize',20);
					plot(cx(end),cy(end),'y.', 'markersize',20);
				end
			end
			drawnow
		end
	end
	fprintf('\n');
	
	%---Save---	
	fprintf('Saving result to %s...\n', SaveFname);
	save(SaveFname, 'GeneratedByInfo', 'FeatObs', 'LFSize', 'CalOptions', 'FileOptions', 'LFMetadata', 'CamInfo');
	
	TotFileTime = TotFileTime + toc;
	MeanFileTime = TotFileTime / ProcessedFileCount;
	fprintf( 'Mean time per file: %.1f min\n', MeanFileTime/60 );
	TimeRemain_s = MeanFileTime * (length(FileList) - ProcessedFileCount - SkippedFileCount);
	fprintf( 'Est time remain: ~%d min\n', ceil(TimeRemain_s/60) );
end


fprintf(' ---Finished finding checkerboard corners---\n');
