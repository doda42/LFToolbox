% LFTestCompare.m - Compare a regression run against a reference run
%
% Usage:
%   Report = LFTestCompare( RunDir, RefDir )
%   Report = LFTestCompare( RunDir, RefDir, Options )
%
% Matches tests and their outputs by name and classifies each:
%   same      : identical checksums
%   differs   : checksums differ; the report lists which values changed and by how much
%   new       : present in the run but not the reference
%   missing   : present in the reference but not the run
%   status    : the test's status changed, e.g. pass -> error
% Differences listed in Tests/ExpectedDiffs.json are labelled 'expected' with their stated reason.
% Runtime and peak memory are reported, and flagged when more than Options.SlowerRatio (default
% 1.2) times the reference, but never count as failures.
%
% Inputs:
%   RunDir, RefDir : run folders as returned by LFTestRunAll
%   Options.ReportFname : where to write the text report, default <RunDir>/Results/Compare.txt
%   Options.SlowerRatio : threshold for flagging time / memory increases, default 1.2
%
% Output:
%   Report : struct with .Lines (the text report) and .Counts (number of results in each class)
%
% See also: LFTestRunAll, LFTestGenerateRef

% Copyright (c) 2026 Donald G. Dansereau

function Report = LFTestCompare( RunDir, RefDir, Options )

if( ~exist('Options', 'var') || isempty(Options) )
    Options = struct;
end
if( ~isfield( Options, 'ReportFname' ) )
    Options.ReportFname = fullfile( RunDir, 'Results', 'Compare.txt' );
end
if( ~isfield( Options, 'SlowerRatio' ) )
    Options.SlowerRatio = 1.2;
end
if( ~isfield( Options, 'IgnoreFields' ) )
    Options.IgnoreFields = {'*GeneratedByInfo.time', '*FilterInfo.time'};  % values that change on every run
end
TestsPath = fileparts( mfilename('fullpath') );
Expected = LoadExpected( fullfile( TestsPath, 'ExpectedDiffs.json' ) );

Lines = {};
Lines{end+1} = sprintf( 'Run:       %s', RunDir );
Lines{end+1} = sprintf( 'Reference: %s', RefDir );
Counts = struct( 'same', 0, 'differs', 0, 'expected', 0, 'new', 0, 'missing', 0, 'status', 0 );

RunGroups = ListGroups( RunDir );
RefGroups = ListGroups( RefDir );
AllGroups = unique( [RunGroups, RefGroups], 'stable' );

for( iGroup = 1:length(AllGroups) )
    Group = AllGroups{iGroup};
    Lines{end+1} = '';
    Lines{end+1} = sprintf( '=== %s ===', Group );
    RunRes = LoadGroup( RunDir, Group );
    RefRes = LoadGroup( RefDir, Group );
    Names = unique( [fieldnames(RunRes)', fieldnames(RefRes)'], 'stable' );
    for( iTest = 1:length(Names) )
        Key = Names{iTest};
        if( ~isfield( RefRes, Key ) )
            [Lines, Counts] = Add( Lines, Counts, 'new', Expected, Group, RunRes.(Key).Name, '', '' );
            continue;
        end
        if( ~isfield( RunRes, Key ) )
            [Lines, Counts] = Add( Lines, Counts, 'missing', Expected, Group, RefRes.(Key).Name, '', '' );
            continue;
        end
        Run = RunRes.(Key);
        Ref = RefRes.(Key);
        Test = Run.Name;
        Perf = PerfNote( Run, Ref, Options.SlowerRatio );
        if( ~strcmp( Run.Status, Ref.Status ) )
            [Lines, Counts] = Add( Lines, Counts, 'status', Expected, Group, Test, '', ...
                sprintf( '%s -> %s %s', Ref.Status, Run.Status, Run.Message ) );
            continue;
        end
        RunOut = OutputMap( Run );
        RefOut = OutputMap( Ref );
        OutNames = unique( [fieldnames(RunOut)', fieldnames(RefOut)'], 'stable' );
        NDiff = 0;
        for( iOut = 1:length(OutNames) )
            OKey = OutNames{iOut};
            if( ~isfield( RefOut, OKey ) )
                [Lines, Counts] = Add( Lines, Counts, 'new', Expected, Group, Test, RunOut.(OKey).Name, '' );
                NDiff = NDiff + 1;
            elseif( ~isfield( RunOut, OKey ) )
                [Lines, Counts] = Add( Lines, Counts, 'missing', Expected, Group, Test, RefOut.(OKey).Name, '' );
                NDiff = NDiff + 1;
            else
                OutName = RunOut.(OKey).Name;
                Diffs = {};
                Diffs = DiffSummary( RunOut.(OKey).Summary, RefOut.(OKey).Summary, OutName, Diffs );
                Diffs = Diffs( ~cellfun( @(D) MatchesAny( Options.IgnoreFields, D.Field ), Diffs ) );
                [Unexplained, Reasons] = SplitExpected( Diffs, Expected, Group, Test, OutName );
                if( ~isempty(Unexplained) )
                    Texts = cellfun( @(D) D.Text, Unexplained, 'UniformOutput', false );
                    Detail = strjoin( Texts(1:min(end,8)), '; ' );
                    if( length(Texts) > 8 )
                        Detail = sprintf( '%s; ... %d more', Detail, length(Texts) - 8 );
                    end
                    if( ~isempty(Reasons) )
                        Detail = sprintf( '%s (+%d expected)', Detail, length(Diffs) - length(Unexplained) );
                    end
                    Counts.differs = Counts.differs + 1;
                    Lines{end+1} = sprintf( '  %-9s %s / %s  %s', 'differs', Test, OutName, Detail );
                    NDiff = NDiff + 1;
                elseif( ~isempty(Reasons) )
                    Counts.expected = Counts.expected + 1;
                    Lines{end+1} = sprintf( '  %-9s %s / %s  [%s]', 'expected', Test, OutName, strjoin( unique(Reasons), '; ' ) );
                    NDiff = NDiff + 1;
                else
                    Counts.same = Counts.same + 1;
                end
            end
        end
        if( NDiff == 0 )
            Lines{end+1} = sprintf( '  same      %s  %s', Test, Perf );
        elseif( ~isempty( Perf ) )
            Lines{end+1} = sprintf( '            %s  %s', Test, Perf );
        end
    end
end

Lines{end+1} = '';
Lines{end+1} = sprintf( 'Outputs same: %d, differs: %d, expected: %d, new: %d, missing: %d; tests changing status: %d', ...
    Counts.same, Counts.differs, Counts.expected, Counts.new, Counts.missing, Counts.status );

Report.Lines = Lines;
Report.Counts = Counts;
Fid = fopen( Options.ReportFname, 'w' );
fprintf( Fid, '%s\n', Lines{:} );
fclose( Fid );
fprintf( '%s\n', Lines{:} );

end

%---------------------------------------------------------------------------------------------------
function [Lines, Counts] = Add( Lines, Counts, Class, Expected, Group, Test, Output, Detail )
Reason = MatchExpected( Expected, Group, Test, Output );
if( ~isempty( Reason ) )
    Class = 'expected';
    Detail = [Detail, ' [', Reason, ']'];
end
Counts.(Class) = Counts.(Class) + 1;
Where = Test;
if( ~isempty( Output ) )
    Where = [Test, ' / ', Output];
end
Lines{end+1} = sprintf( '  %-9s %s  %s', Class, Where, Detail );
end

%---------------------------------------------------------------------------------------------------
function Note = PerfNote( Run, Ref, Ratio )
Note = '';
PerfFields = {'Time_s', 'PeakMem_MB', 'BaseMem_MB'};
if( ~all( isfield( Run, PerfFields ) ) || ~all( isfield( Ref, PerfFields ) ) )
    return;  % killed tests record no time or memory
end
if( IsNum(Run.Time_s) && IsNum(Ref.Time_s) && Ref.Time_s > 1 && Run.Time_s > Ratio*Ref.Time_s )
    Note = [Note, sprintf( '(slower: %.1f s vs %.1f s) ', Run.Time_s, Ref.Time_s )];
end
RunMem = Run.PeakMem_MB - Run.BaseMem_MB;
RefMem = Ref.PeakMem_MB - Ref.BaseMem_MB;
if( IsNum(RunMem) && IsNum(RefMem) && RefMem > 100 && RunMem > Ratio*RefMem )
    Note = [Note, sprintf( '(more memory: %.0f MB vs %.0f MB above baseline) ', RunMem, RefMem )];
end
end

%---------------------------------------------------------------------------------------------------
% Killed tests record no time or memory
function Is = IsNum( x )
Is = isnumeric(x) && isscalar(x);
end

%---------------------------------------------------------------------------------------------------
function Diffs = DiffSummary( A, B, Path, Diffs )
% Compare two summaries from LFTestSummarise. Each difference is a struct with .Field, the dotted
% path to the value (starting with the output name), and .Text, a human-readable description.
if( isfield( A, 'Hash' ) && isfield( B, 'Hash' ) && isequal( A.Hash, B.Hash ) && isequal( A.Size(:), B.Size(:) ) )
    return;
end
if( isequal( A, B ) ) % summaries without a hash, e.g. function handles, that match exactly
    return;
end
if( ~strcmp( A.Class, B.Class ) )
    Diffs{end+1} = D( Path, sprintf( 'class %s -> %s', B.Class, A.Class ) );
    return;
end
if( isfield( A, 'Entries' ) || isfield( B, 'Entries' ) )
    AE = EntryMap( A );
    BE = EntryMap( B );
    Keys = unique( [fieldnames(AE)', fieldnames(BE)'], 'stable' );
    for( i = 1:length(Keys) )
        K = Keys{i};
        if( ~isfield( BE, K ) )
            Diffs{end+1} = D( [Path, '.', AE.(K).Name], 'new' );
        elseif( ~isfield( AE, K ) )
            Diffs{end+1} = D( [Path, '.', BE.(K).Name], 'removed' );
        else
            Diffs = DiffSummary( AE.(K).Summary, BE.(K).Summary, [Path, '.', AE.(K).Name], Diffs );
        end
    end
    return;
end
if( ~isequal( A.Size(:), B.Size(:) ) )
    Detail = sprintf( 'size [%s] -> [%s]', num2str(B.Size(:)'), num2str(A.Size(:)') );
    if( isfield( A, 'Text' ) && isfield( B, 'Text' ) )
        Detail = sprintf( '"%s" -> "%s"', Shorten( B.Text ), Shorten( A.Text ) );
    end
    Diffs{end+1} = D( Path, Detail );
    return;
end
if( isfield( A, 'Elements' ) )
    AEl = ToCell( A.Elements );
    BEl = ToCell( B.Elements );
    for( i = 1:min( length(AEl), length(BEl) ) )
        Diffs = DiffSummary( AEl{i}, BEl{i}, sprintf( '%s{%d}', Path, i ), Diffs );
    end
    return;
end
if( isfield( A, 'Text' ) )
    Diffs{end+1} = D( Path, sprintf( '"%s" -> "%s"', Shorten( B.Text ), Shorten( A.Text ) ) );
    return;
end
if( isfield( A, 'Values' ) && isfield( B, 'Values' ) )
    Diffs{end+1} = D( Path, sprintf( 'values max abs diff %.3g', max( abs( A.Values(:) - B.Values(:) ) ) ) );
    return;
end
if( isfield( A, 'Mean' ) && isfield( B, 'Mean' ) )
    Scale = max( abs( [B.Min, B.Max] ) );
    Diffs{end+1} = D( Path, sprintf( 'mean %.6g -> %.6g, std %.6g -> %.6g, range [%.4g %.4g] -> [%.4g %.4g] (rel. mean diff %.2g)', ...
        B.Mean, A.Mean, B.Std, A.Std, B.Min, B.Max, A.Min, A.Max, abs(A.Mean - B.Mean) / max( Scale, eps ) ) );
    return;
end
Diffs{end+1} = D( Path, 'content differs' );
end

%---------------------------------------------------------------------------------------------------
function Diff = D( Field, Detail )
Diff.Field = Field;
Diff.Text = sprintf( '%s: %s', Field, Detail );
end

%---------------------------------------------------------------------------------------------------
function [Unexplained, Reasons] = SplitExpected( Diffs, Expected, Group, Test, Output )
% A difference is expected if an ExpectedDiffs entry matches its group, test and output, and
% either lists no Fields (the whole output may change) or lists a Fields pattern matching it. If
% the entry has Change, e.g. 'new', only differences of that kind are excused.
Unexplained = {};
Reasons = {};
for( i = 1:length(Diffs) )
    Reason = '';
    for( j = 1:length(Expected) )
        E = Expected{j};
        if( ~( Wild( E.Group, Group ) && Wild( E.Test, Test ) && ( ~isfield( E, 'Output' ) || Wild( E.Output, Output ) ) ) )
            continue;
        end
        if( isfield( E, 'Change' ) && ~endsWith( Diffs{i}.Text, [': ', E.Change] ) )
            continue;  % e.g. Change 'new' excuses only newly added fields, not changed values
        end
        if( ~isfield( E, 'Fields' ) || MatchesAny( E.Fields, Diffs{i}.Field ) )
            Reason = E.Reason;
            break;
        end
    end
    if( isempty(Reason) )
        Unexplained{end+1} = Diffs{i};
    else
        Reasons{end+1} = Reason;
    end
end
end

%---------------------------------------------------------------------------------------------------
function Match = MatchesAny( Patterns, Str )
if( ischar(Patterns) )
    Patterns = {Patterns};
end
Match = false;
for( i = 1:length(Patterns) )
    if( Wild( Patterns{i}, Str ) )
        Match = true;
        return;
    end
end
end

%---------------------------------------------------------------------------------------------------
function Txt = Shorten( Txt )
Txt = strrep( char(Txt), newline, ' ' );
if( length(Txt) > 60 )
    Txt = [Txt(1:57), '...'];
end
end

%---------------------------------------------------------------------------------------------------
function Map = EntryMap( S )
Map = struct;
if( ~isfield( S, 'Entries' ) || isempty( S.Entries ) )
    return;
end
E = ToCell( S.Entries );
for( i = 1:length(E) )
    Map.(matlab.lang.makeValidName( E{i}.Name, 'ReplacementStyle', 'hex' )) = E{i};
end
end

%---------------------------------------------------------------------------------------------------
function Map = OutputMap( Result )
Map = struct;
if( ~isfield( Result, 'Outputs' ) || isempty( Result.Outputs ) )
    return;
end
O = ToCell( Result.Outputs );
for( i = 1:length(O) )
    Map.(matlab.lang.makeValidName( O{i}.Name )) = O{i};
end
end

%---------------------------------------------------------------------------------------------------
function C = ToCell( X )
if( iscell(X) )
    C = X;
else
    C = num2cell( X );
end
end

%---------------------------------------------------------------------------------------------------
function Groups = ListGroups( RunDir )
Files = dir( fullfile( RunDir, 'Results', '*.json' ) );
Groups = {};
for( i = 1:length(Files) )
    [~, Name] = fileparts( Files(i).name );
    if( ~strcmp( Name, 'Run' ) )
        Groups{end+1} = Name;
    end
end
end

%---------------------------------------------------------------------------------------------------
function Map = LoadGroup( RunDir, Group )
Map = struct;
Fname = fullfile( RunDir, 'Results', [Group, '.json'] );
if( ~exist( Fname, 'file' ) )
    return;
end
G = jsondecode( fileread( Fname ) );
if( ~isfield( G, 'Results' ) || isempty( G.Results ) )
    return;
end
R = ToCell( G.Results );
for( i = 1:length(R) )
    Map.(matlab.lang.makeValidName( R{i}.Name )) = R{i};
end
end

%---------------------------------------------------------------------------------------------------
function Expected = LoadExpected( Fname )
Expected = {};
if( exist( Fname, 'file' ) )
    E = jsondecode( fileread( Fname ) );
    if( ~isempty(E) )
        Expected = ToCell( E );
    end
end
end

%---------------------------------------------------------------------------------------------------
function Reason = MatchExpected( Expected, Group, Test, Output )
% Each expected difference has Group, Test and optionally Output, matched as wildcards ('*')
Reason = '';
for( i = 1:length(Expected) )
    E = Expected{i};
    if( Wild( E.Group, Group ) && Wild( E.Test, Test ) && ...
            ( ~isfield( E, 'Output' ) || Wild( E.Output, Output ) ) )
        % Entries listing Fields only excuse new / missing outputs they name, never status changes
        if( isfield( E, 'Fields' ) && ~MatchesAny( E.Fields, Output ) )
            continue;
        end
        Reason = E.Reason;
        return;
    end
end
end

%---------------------------------------------------------------------------------------------------
function Match = Wild( Pattern, Str )
Match = ~isempty( regexp( Str, ['^', regexprep( regexptranslate( 'escape', Pattern ), '\\\*', '.*' ), '$'], 'once' ) );
end
