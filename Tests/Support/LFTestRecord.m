% LFTestRecord.m - Run one regression test and record its outcome
%
% Usage:
%   Result = LFTestRecord( Name, TestFn )
%
% Calls TestFn, which takes no arguments and returns a struct of named outputs (or [] for none),
% and records:
%   .Name       : the test name
%   .Status     : 'pass', 'error' or 'skipped'
%   .Message    : error or skip message, empty on pass
%   .Time_s     : wall-clock time
%   .PeakMem_MB : peak resident memory of the Matlab process during the test, Linux only
%   .BaseMem_MB : resident memory before the test started
%   .Outputs    : list of {Name, Summary}, one per output, see LFTestSummarise
%
% A test signals that it cannot run, e.g. because optional data is absent, by calling LFTestSkip.
%
% See also: LFTestSkip, LFTestSummarise, LFTestPeakMem

% Copyright (c) 2026 Donald G. Dansereau

function Result = LFTestRecord( Name, TestFn )

Result.Name = Name;

%---After a restart (see LFTestRunAll), tests that already ran are not repeated---
SkipFname = getenv( 'LFTEST_SKIP_FNAME' );
if( ~isempty( SkipFname ) && exist( SkipFname, 'file' ) && ...
        ismember( Name, splitlines( strtrim( fileread( SkipFname ) ) ) ) )
    Result.Status = 'resumed';
    return;
end

fprintf( '\n---Test %s---\n', Name );
Result.Status = 'pass';
Result.Message = '';
Result.Time_s = NaN;
Result.PeakMem_MB = NaN;
Result.BaseMem_MB = NaN;
Result.Outputs = [];

[~, Result.BaseMem_MB] = LFTestPeakMem( 'read' );
LFTestPeakMem( 'reset' );
TimerStart = tic;
Outputs = [];
try
    Outputs = TestFn();
catch Err
    if( strcmp( Err.identifier, 'LFTest:Skip' ) )
        Result.Status = 'skipped';
        Result.Message = Err.message;
    else
        Result.Status = 'error';
        Result.Message = sprintf( '%s: %s', Err.identifier, Err.message );
        if( ~isempty(Err.stack) )
            Result.Message = sprintf( '%s (%s line %d)', Result.Message, Err.stack(1).name, Err.stack(1).line );
        end
    end
end
Result.Time_s = toc( TimerStart );
Result.PeakMem_MB = LFTestPeakMem( 'read' );
close all force

%---Summarise outputs; a failure here is recorded against this test, not the whole group---
if( isstruct(Outputs) && ~isempty(Outputs) )
    Names = fieldnames( Outputs );
    OutList = cell( 1, length(Names) );
    try
        for( i = 1:length(Names) )
            Entry.Name = Names{i};
            Entry.Summary = LFTestSummarise( Outputs.(Names{i}) );
            OutList{i} = Entry;
        end
        Result.Outputs = [OutList{:}];
    catch Err
        Result.Status = 'error';
        Result.Message = sprintf( 'summarising output %s failed: %s', Names{i}, Err.message );
    end
end

fprintf( '---%s: %s (%.1f s, peak %.0f MB)---\n', Name, Result.Status, Result.Time_s, Result.PeakMem_MB );

%---Keep a copy, so results survive if the group's process is killed later, e.g. out of memory---
PartialFname = getenv( 'LFTEST_PARTIAL' );
if( ~isempty( PartialFname ) )
    Fid = fopen( PartialFname, 'a' );
    fprintf( Fid, '%s\n', jsonencode( Result ) );
    fclose( Fid );
end
if( ~strcmp( Result.Status, 'pass' ) )
    fprintf( '   %s\n', Result.Message );
end

end
