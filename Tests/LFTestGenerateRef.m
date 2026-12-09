% LFTestGenerateRef.m - Generate reference results by running the suite on another toolbox version
%
% Usage:
%   RefDir = LFTestGenerateRef( Ref )
%   RefDir = LFTestGenerateRef( Ref, Options )
%
% Exports the toolbox at git ref Ref (a tag, branch or commit) using git archive, which leaves the
% repository untouched, then runs the regression suite on that export with this version's tests.
% The result is a run folder that later runs are compared against with LFTestCompare. Generating
% the reference on the same machine and Matlab version as the runs it is compared to allows exact,
% checksum-level comparison.
%
% Ref can instead be a path to a folder holding a toolbox copy, for when git is not available.
%
% Inputs:
%   Ref     : git ref, e.g. 'master', 'v0.5.3', a commit hash, or a toolbox folder
%   Options : any field of LFTestConfig, plus
%       .RepoPath : git repository to export from, default the one containing this Tests folder
%
% Output:
%   RefDir : the run folder holding the reference results
%
% Example:
%   RefDir = LFTestGenerateRef( 'master' );
%   RunDir = LFTestRunAll;
%   LFTestCompare( RunDir, RefDir );
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFTestRunAll, LFTestCompare

% Copyright (c) 2026 Donald G. Dansereau

function RefDir = LFTestGenerateRef( Ref, Options )

if( ~exist('Options', 'var') || isempty(Options) )
    Options = struct;
end
TestsPath = fileparts( mfilename('fullpath') );
if( ~isfield( Options, 'RepoPath' ) )
    Options.RepoPath = fileparts( TestsPath );
end
Config = LFTestConfig( Options );

if( exist( Ref, 'dir' ) )
    %---A toolbox folder---
    ToolboxPath = Ref;
    [~, Label] = fileparts( Ref );
    RefDescription = Ref;
else
    %---A git ref: export it---
    [Status, Commit] = system( sprintf( 'git -C "%s" rev-parse --verify "%s^{commit}"', Options.RepoPath, Ref ) );
    if( Status ~= 0 )
        error( 'LFTest:BadRef', 'Not a git ref in %s: %s', Options.RepoPath, Ref );
    end
    Commit = strtrim( Commit );
    Label = regexprep( Ref, '[^A-Za-z0-9._-]', '_' );
    ToolboxPath = fullfile( Config.WorkRoot, 'Toolboxes', sprintf( '%s_%s', Label, Commit(1:7) ) );
    if( ~exist( ToolboxPath, 'dir' ) )
        mkdir( ToolboxPath );
        fprintf( 'Exporting %s (%s) to %s\n', Ref, Commit(1:7), ToolboxPath );
        Cmd = sprintf( 'git -C "%s" archive "%s" | tar -x -C "%s"', Options.RepoPath, Commit, ToolboxPath );
        if( system( Cmd ) ~= 0 )
            rmdir( ToolboxPath, 's' );
            error( 'LFTest:Export', 'Failed to export %s', Ref );
        end
    end
    RefDescription = sprintf( '%s %s', Ref, Commit );
end

Options.ToolboxPath = ToolboxPath;
Options.Label = ['ref_', Label];
Options.ToolboxRef = RefDescription;
RefDir = LFTestRunAll( Options );

end
