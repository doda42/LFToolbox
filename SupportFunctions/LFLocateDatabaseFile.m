% LFLocateDatabaseFile - find a white image or calibration database file
%
% Usage:
%     DatabasePath = LFLocateDatabaseFile( DatabasePath, DatabaseFname )
%
% Used by LFUtilDecodeLytroFolder and LFCalDispRectIntrinsics. DatabasePath may be given as:
%     - the full path of the database file, returned unchanged;
%     - the folder holding the file named DatabaseFname;
%     - a folder above it: the folder is searched recursively for DatabaseFname.
% It is an error if the file is not found, or if the search finds more than one.
%
% Inputs:
%
%     DatabasePath : path to the database file, its folder, or a folder above it
%     DatabaseFname : filename of the database, e.g. 'WhiteImageDatabase.json'
%
% Outputs:
%
%     DatabasePath : full path of the database file
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFUtilDecodeLytroFolder, LFUtilProcessWhiteImages, LFUtilProcessCalibrations

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% 2026: help header

function DatabasePath = LFLocateDatabaseFile( DatabasePath, DatabaseFname )
if( exist(DatabasePath,'file') ~= 2 ) % check if file not found: exist returns 2 if a file is found
	if( isdir( DatabasePath ) ) % check if a folder is being specified 
		TentativeFullPath =  ...
			fullfile( DatabasePath, DatabaseFname ); % try adding fname to path
		if( exist(TentativeFullPath,'file') ~= 2 )  % check if new attempt is found
			% not found, try finding a database under the requested folder
			FoundFiles = LFFindFilesRecursive( DatabasePath, DatabaseFname );
			NumFound = length(FoundFiles);
			if( NumFound ~= 1 )
				ErrorMessage = sprintf( ...
					'Needed 1 database file, found %d named ''%s'' under folder ''%s''\n', NumFound, ...
					DatabaseFname, DatabasePath );
				error( ErrorMessage );
			else
				TentativeFullPath = fullfile( DatabasePath, FoundFiles{1} );
			end
		end
		DatabasePath = TentativeFullPath;
		fprintf('Using %s\n', DatabasePath);
	else
		error('Unable to locate database file %s', DatabasePath); % shouldn't happen
	end
end
end
