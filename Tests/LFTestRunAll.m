% LFTestRunAll.m - Run the toolbox regression test suite
%
% Usage:
%   RunDir = LFTestRunAll
%   RunDir = LFTestRunAll( Options )
%
% Runs every test group listed in LFTestGroups on a toolbox, by default the one this Tests folder
% belongs to, and saves the results. Each group runs in its own Matlab process (matlab -batch) with
% a clean path, so groups cannot interfere with each other, the user's startup.m does not affect
% the result, and peak memory can be measured per test.
%
% Test data is copied into a fresh working folder for every run; the toolbox writes its outputs
% next to its inputs, so the original data is never modified.
%
% Only one run may be active at a time, enforced with a lock file in Config.WorkRoot. On Linux,
% run_tests.sh additionally caps memory so a runaway test cannot exhaust the machine.
%
% Optional Input:
%   Options : any field of LFTestConfig, plus
%       .ToolboxPath : toolbox to test, default the parent folder of this Tests folder
%             .Label : name for the run, default 'current'
%       .ToolboxRef  : description of the toolbox version for the record, e.g. a git ref, default
%                      the commit of ToolboxPath if it is a git checkout
%
% Output:
%   RunDir : folder containing Results/<Group>.json, Results/Run.json and Logs/<Group>.log
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFTestConfig, LFTestGenerateRef, LFTestCompare

% Copyright (c) 2026 Donald G. Dansereau

function RunDir = LFTestRunAll( Options )

if( ~exist('Options', 'var') || isempty(Options) )
    Options = struct;
end
TestsPath = fileparts( mfilename('fullpath') );
addpath( fullfile( TestsPath, 'Support' ) );

DefaultToolboxPath = fileparts( TestsPath );
Extra = struct( 'ToolboxPath', DefaultToolboxPath, 'Label', 'current', 'ToolboxRef', '' );
ExtraNames = fieldnames( Extra );
for( i = 1:length(ExtraNames) )
    if( ~isfield( Options, ExtraNames{i} ) )
        Options.(ExtraNames{i}) = Extra.(ExtraNames{i});
    end
end
Config = LFTestConfig( Options );

%---Lock: one run at a time---
if( ~exist( Config.WorkRoot, 'dir' ) )
    mkdir( Config.WorkRoot );
end
LockFname = fullfile( Config.WorkRoot, 'LFTest.lock' );
AcquireLock( LockFname );
LockCleanup = onCleanup( @() delete( LockFname ) );

%---Run folder---
RunName = sprintf( '%s_%s', Config.Label, char( datetime('now', 'Format', 'yyyyMMdd_HHmmss') ) );
RunDir = fullfile( Config.WorkRoot, 'Runs', RunName );
mkdir( fullfile( RunDir, 'Results' ) );
mkdir( fullfile( RunDir, 'Logs' ) );
mkdir( fullfile( RunDir, 'Scratch' ) );
fprintf( 'Regression run %s\n  toolbox: %s\n  output: %s\n', RunName, Config.ToolboxPath, RunDir );

%---Provenance---
Run.Label = Config.Label;
Run.ToolboxPath = Config.ToolboxPath;
Run.ToolboxRef = Config.ToolboxRef;
if( isempty( Run.ToolboxRef ) )
    Run.ToolboxRef = GitCommit( Config.ToolboxPath );
end
Run.TestsCommit = GitCommit( TestsPath );
Run.MatlabVersion = version;
Run.Computer = computer;
[~, Host] = system( 'hostname' );
Run.Host = strtrim( Host );
Run.Level = Config.Level;
Run.StartTime = char( datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss') );

%---Prepare data---
SamplesPath = '';
if( ~isempty( Config.SamplePackZip ) )
    % Unpack once per sample pack version into a shared, read-only folder; each run links to it
    Run.SamplePackSha256 = LFTestSha256File( Config.SamplePackZip );
    SharedSamples = fullfile( Config.WorkRoot, ['Samples_', Run.SamplePackSha256(1:12)] );
    if( ~exist( fullfile( SharedSamples, 'LFTestUnpacked.txt' ), 'file' ) )
        fprintf( 'Unpacking sample pack to %s...\n', SharedSamples );
        if( exist( SharedSamples, 'dir' ) )  % left over from an interrupted unpack
            fileattrib( SharedSamples, '+w', '', 's' );
            rmdir( SharedSamples, 's' );
        end
        unzip( Config.SamplePackZip, SharedSamples );
        Fid = fopen( fullfile( SharedSamples, 'LFTestUnpacked.txt' ), 'w' );
        fprintf( Fid, '%s\n', Config.SamplePackZip );
        fclose( Fid );
        if( isunix )
            system( sprintf( 'chmod -R a-w "%s"', SharedSamples ) );
        end
    end
    SamplesPath = fullfile( RunDir, 'Data', 'Samples' );
    LFTestLinkTree( SharedSamples, SamplesPath );
    delete( fullfile( SamplesPath, 'LFTestUnpacked.txt' ) );
    if( ~exist( fullfile( SamplesPath, 'Cameras' ), 'dir' ) )
        error( 'LFTest:Setup', 'Sample pack not found in the expected layout under %s', SamplesPath );
    end
end

%---Run each group in its own Matlab process---
SupportPath = fullfile( TestsPath, 'Support' );
CasesPath = fullfile( TestsPath, 'Cases' );
Run.Groups = struct( 'Group', {}, 'ExitCode', {}, 'ResultsFname', {} );
for( iGroup = 1:length(Config.Groups) )
    Group = Config.Groups{iGroup};
    fprintf( 'Group %s... ', Group );

    GroupConfig = Config;
    GroupConfig.Group = Group;
    GroupConfig.RunDir = RunDir;
    GroupConfig.SamplesPath = SamplesPath;
    GroupConfig.ScratchPath = fullfile( RunDir, 'Scratch', Group );
    GroupConfig.ResultsFname = fullfile( RunDir, 'Results', [Group, '.json'] );
    mkdir( GroupConfig.ScratchPath );
    GroupConfigFname = fullfile( RunDir, 'Logs', [Group, '_config.json'] );
    Fid = fopen( GroupConfigFname, 'w' );
    fprintf( Fid, '%s', jsonencode( GroupConfig, 'PrettyPrint', true ) );
    fclose( Fid );

    LogFname = fullfile( RunDir, 'Logs', [Group, '.log'] );
    MatlabCmd = sprintf( 'restoredefaultpath; addpath(''%s''); addpath(''%s''); LFTestRunGroup(''%s'')', ...
        SupportPath, CasesPath, GroupConfigFname );
    PartialFname = [GroupConfig.ResultsFname, '.partial'];
    SkipFname = [GroupConfig.ResultsFname, '.skip'];

    % If the group's process is killed, e.g. for running out of memory, record the test that was
    % running as an error and start the group again after it, keeping the results so far
    GroupTimer = tic;
    AllResults = {};
    for( Attempt = 1:Config.MaxGroupRestarts+1 )
        if( Attempt == 1 )
            Redirect = '>';
        else
            Redirect = '>>';
        end
        ShellCmd = sprintf( 'LFTEST_SKIP_FNAME="%s" "%s" -batch "%s" %s "%s" 2>&1', ...
            SkipFname, Config.MatlabCmd, MatlabCmd, Redirect, LogFname );
        PrevDir = cd( RunDir );  % neutral start folder, keeps startup.m in the user's folders out of the way
        ExitCode = system( ShellCmd );
        cd( PrevDir );

        if( exist( GroupConfig.ResultsFname, 'file' ) )
            GroupOut = jsondecode( fileread( GroupConfig.ResultsFname ) );
            AllResults = [AllResults, DropResumed( AsCell( GroupOut.Results ) )];
            if( Attempt > 1 )
                GroupOut.Results = AllResults;
                GroupOut.Message = strtrim( sprintf( '%s restarted %d times after the process was killed', ...
                    GroupOut.Message, Attempt-1 ) );
                SaveJson( GroupConfig.ResultsFname, GroupOut );
            end
            break;
        end

        [Recovered, KilledTest] = RecoverResults( PartialFname, LogFname, ExitCode );
        AllResults = [AllResults, DropResumed( Recovered )];
        if( exist( PartialFname, 'file' ) )
            delete( PartialFname );
        end
        GroupOut = struct( 'Group', Group, 'Status', 'killed', 'Message', sprintf( ...
            'group process exited with code %d before saving; later tests did not run', ExitCode ), ...
            'Results', {AllResults} );
        SaveJson( GroupConfig.ResultsFname, GroupOut );
        if( isempty( KilledTest ) || Attempt > Config.MaxGroupRestarts )
            break;
        end
        delete( GroupConfig.ResultsFname );
        Names = cellfun( @(R) R.Name, AllResults, 'UniformOutput', false );
        Fid = fopen( SkipFname, 'w' );
        fprintf( Fid, '%s\n', Names{:} );
        fclose( Fid );
        fprintf( 'killed during %s, restarting... ', KilledTest );
    end
    if( exist( SkipFname, 'file' ) )
        delete( SkipFname );
    end

    Run.Groups(end+1) = struct( 'Group', Group, 'ExitCode', ExitCode, 'ResultsFname', GroupConfig.ResultsFname );
    fprintf( 'exit code %d, %.0f s\n', ExitCode, toc(GroupTimer) );
    PrintGroupSummary( GroupConfig.ResultsFname, LogFname );
end

Run.EndTime = char( datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss') );
Fid = fopen( fullfile( RunDir, 'Results', 'Run.json' ), 'w' );
fprintf( Fid, '%s', jsonencode( Run, 'PrettyPrint', true ) );
fclose( Fid );
fprintf( 'Done: %s\n', RunDir );

end

%---------------------------------------------------------------------------------------------------
function AcquireLock( LockFname )
if( exist( LockFname, 'file' ) )
    OtherPid = str2double( strtrim( fileread( LockFname ) ) );
    StillRunning = true;
    if( isunix && ~ismac && ~isnan(OtherPid) )
        StillRunning = exist( sprintf('/proc/%d', OtherPid), 'dir' );
    end
    if( StillRunning )
        error( 'LFTest:Locked', ['Another regression run appears to be active (lock file %s). ', ...
            'If not, delete the lock file and retry.'], LockFname );
    end
    fprintf( 'Removing stale lock file from process %d\n', OtherPid );
end
Fid = fopen( LockFname, 'w' );
fprintf( Fid, '%d', feature('getpid') );
fclose( Fid );
end

%---------------------------------------------------------------------------------------------------
function Commit = GitCommit( Path )
Commit = '';
[Status, Out] = system( sprintf( 'git -C "%s" rev-parse HEAD', Path ) );
if( Status == 0 )
    Commit = strtrim( Out );
    [~, Dirty] = system( sprintf( 'git -C "%s" status --porcelain', Path ) );
    if( ~isempty( strtrim(Dirty) ) )
        Commit = [Commit, '+uncommitted'];
    end
end
end

%---------------------------------------------------------------------------------------------------
function [Results, KilledTest] = RecoverResults( PartialFname, LogFname, ExitCode )
% The group's process died before saving, e.g. killed for running out of memory: the results it
% recorded, plus an error for the test that was running
Results = {};
KilledTest = '';
if( exist( PartialFname, 'file' ) )
    Lines = splitlines( strtrim( fileread( PartialFname ) ) );
    for( i = 1:length(Lines) )
        if( ~isempty( Lines{i} ) )
            Results{end+1} = jsondecode( Lines{i} );
        end
    end
end
Started = regexp( fileread( LogFname ), '---Test (\S+)---', 'tokens' );
if( ~isempty( Started ) )
    Running = Started{end}{1};
    Done = cellfun( @(R) R.Name, Results, 'UniformOutput', false );
    if( ~ismember( Running, Done ) )
        Results{end+1} = struct( 'Name', Running, 'Status', 'error', 'Message', sprintf( ...
            'LFTest:Killed: the group''s process died during this test, exit code %d (out of memory?)', ...
            ExitCode ), 'Time_s', NaN, 'PeakMem_MB', NaN );
        KilledTest = Running;
    end
end
end

%---------------------------------------------------------------------------------------------------
function C = AsCell( Results )
if( isempty( Results ) )
    C = {};
elseif( isstruct( Results ) )
    C = num2cell( Results(:)' );
else
    C = Results(:)';
end
end

%---------------------------------------------------------------------------------------------------
function Results = DropResumed( Results )
% Placeholders for tests that already ran before a restart
Keep = cellfun( @(R) ~strcmp( R.Status, 'resumed' ), Results );
Results = Results(Keep);
end

%---------------------------------------------------------------------------------------------------
function SaveJson( Fname, S )
Fid = fopen( Fname, 'w' );
fprintf( Fid, '%s', jsonencode( S, 'PrettyPrint', true ) );
fclose( Fid );
end

%---------------------------------------------------------------------------------------------------
function PrintGroupSummary( ResultsFname, LogFname )
if( ~exist( ResultsFname, 'file' ) )
    fprintf( '  no results written, see %s\n', LogFname );
    return;
end
GroupOut = jsondecode( fileread( ResultsFname ) );
if( ~strcmp( GroupOut.Status, 'ran' ) )
    fprintf( '  group error: %s\n', GroupOut.Message );
end
Results = GroupOut.Results;
if( isempty(Results) )
    return;
end
if( isstruct(Results) )
    Results = num2cell( Results );
end
for( i = 1:length(Results) )
    R = Results{i};
    fprintf( '  %-40s %-8s %8.1f s %8.0f MB\n', R.Name, R.Status, R.Time_s, R.PeakMem_MB );
    if( ~strcmp( R.Status, 'pass' ) )
        fprintf( '      %s\n', R.Message );
    end
end
end
