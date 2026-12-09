% LFTestRunGroup.m - Run one regression test group, in its own Matlab process
%
% Usage:
%   LFTestRunGroup( GroupConfigFname )
%
% Called by LFTestRunAll in a fresh Matlab process (matlab -batch). Reads the group settings
% from GroupConfigFname (JSON), puts only the toolbox under test on the path, makes figures
% invisible, limits computational threads, runs the group, and writes the group's results to
% the JSON file named in the settings.
%
% The process is expected to start with a clean path (restoredefaultpath) and only Tests/Support
% and Tests/Cases added, so that the user's startup.m and other toolbox copies cannot interfere.
%
% See also: LFTestRunAll, LFTestRecord

% Copyright (c) 2026 Donald G. Dansereau

function LFTestRunGroup( GroupConfigFname )

GroupConfig = jsondecode( fileread( GroupConfigFname ) );

%---Environment: headless, limited threads, only the toolbox under test on the path---
set( groot, 'DefaultFigureVisible', 'off' );
set( groot, 'DefaultFigureWindowStyle', 'normal' );
maxNumCompThreads( GroupConfig.NumThreads );

addpath( GroupConfig.ToolboxPath );
LFMatlabPathSetup;
AddonPaths = {};
if( ~isempty( GroupConfig.AddonPaths ) )
    AddonPaths = cellstr( GroupConfig.AddonPaths );
end
for( iAddon = 1:numel( AddonPaths ) )
    addpath( AddonPaths{iAddon} );
    Setup = dir( fullfile( AddonPaths{iAddon}, '*MatlabPathSetup.m' ) );
    for( iSetup = 1:length( Setup ) )
        feval( regexprep( Setup(iSetup).name, '\.m$', '' ) );
    end
end

%---Test-only patches for old versions, ahead of the toolbox on the path; see Tests/Patches---
Patches = {};
if( GroupConfig.ApplyPatches && LFTestIsV05 )
    PatchPath = fullfile( GroupConfig.TestsPath, 'Patches', 'v0.5' );
    addpath( PatchPath );
    PatchFiles = dir( fullfile( PatchPath, '*.m' ) );
    Patches = {PatchFiles.name};
end

GroupOut.Group = GroupConfig.Group;
GroupOut.ToolboxVersion = LFToolboxVersion;
GroupOut.Patches = Patches;
GroupOut.MatlabVersion = version;
GroupOut.StartTime = char( datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss') );

%---Run the group---
% LFTestRecord appends each result to a partial file, used by LFTestRunAll if this process dies
setenv( 'LFTEST_PARTIAL', [GroupConfig.ResultsFname, '.partial'] );
GroupFn = ['LFTestGroup', GroupConfig.Group];
try
    Results = feval( GroupFn, GroupConfig );
    GroupOut.Status = 'ran';
    GroupOut.Message = '';
catch Err
    Results = [];
    GroupOut.Status = 'error';
    GroupOut.Message = sprintf( '%s: %s', Err.identifier, Err.message );
    fprintf( 'Group %s failed: %s\n', GroupConfig.Group, GroupOut.Message );
end
GroupOut.Results = Results;
GroupOut.EndTime = char( datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss') );

%---Save---
Fid = fopen( GroupConfig.ResultsFname, 'w' );
fprintf( Fid, '%s', jsonencode( GroupOut, 'PrettyPrint', true ) );
fclose( Fid );

end
