% LFCalDatabaseOptions - set where to find the calibration database, called by LFUtilDecodeLytroFolder and LFCalDispRectIntrinsics
%
% Usage:
%     RectOptions = LFCalDatabaseOptions( RectOptions, DefaultPath )
%
% Sets RectOptions.CalibrationDatabaseFname, default 'CalibrationDatabase.json', and
% RectOptions.CalibrationDatabasePath, default DefaultPath.
%
% In toolbox v0.5 CalibrationDatabaseFname held the folder as well as the file name. Given that way,
% without CalibrationDatabasePath, it is split into the two, with a warning, ID
% LFToolbox:MovedOption.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFUtilDecodeLytroFolder, LFCalDispRectIntrinsics, LFLocateDatabaseFile

% Copyright (c) 2013-2020 Donald G. Dansereau
% 2026: shared by LFUtilDecodeLytroFolder and LFCalDispRectIntrinsics; accepts the v0.5 form

function RectOptions = LFCalDatabaseOptions( RectOptions, DefaultPath )

if( isfield( RectOptions, 'CalibrationDatabaseFname' ) && ~isfield( RectOptions, 'CalibrationDatabasePath' ) )
    [Path, Name, Ext] = fileparts( RectOptions.CalibrationDatabaseFname );
    if( ~isempty( Path ) )
        warning( 'LFToolbox:MovedOption', ['RectOptions.CalibrationDatabaseFname now holds only the ', ...
            'file name, and CalibrationDatabasePath the folder; splitting %s'], ...
            RectOptions.CalibrationDatabaseFname );
        RectOptions.CalibrationDatabasePath = Path;
        RectOptions.CalibrationDatabaseFname = [Name, Ext];
    end
end
RectOptions = LFDefaultField( 'RectOptions', 'CalibrationDatabaseFname', 'CalibrationDatabase.json' );
RectOptions = LFDefaultField( 'RectOptions', 'CalibrationDatabasePath', DefaultPath );

end
