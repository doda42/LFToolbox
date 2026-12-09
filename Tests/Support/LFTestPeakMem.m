% LFTestPeakMem.m - Measure memory use of this Matlab process
%
% Usage:
%   LFTestPeakMem( 'reset' )
%   [PeakMB, CurMB] = LFTestPeakMem( 'read' )
%
% On Linux, 'reset' clears the kernel's record of peak resident memory for this process, and
% 'read' returns the peak since the last reset, and the current resident memory, in MB. Together
% these give the peak memory of a single test. On other platforms both outputs are NaN.
%
% See also: LFTestRecord

% Copyright (c) 2026 Donald G. Dansereau

function [PeakMB, CurMB] = LFTestPeakMem( Action )

PeakMB = NaN;
CurMB = NaN;
if( ~isunix || ismac )
    return;
end

Pid = feature('getpid');
switch( Action )
    case 'reset'
        Fid = fopen( sprintf('/proc/%d/clear_refs', Pid), 'w' );
        if( Fid > 0 )
            fprintf( Fid, '5' );
            fclose( Fid );
        end

    case 'read'
        Txt = fileread( sprintf('/proc/%d/status', Pid) );
        PeakMB = ReadField( Txt, 'VmHWM' );
        CurMB = ReadField( Txt, 'VmRSS' );

    otherwise
        error( 'LFTest:BadArg', 'Unrecognised action %s', Action );
end

end

%---------------------------------------------------------------------------------------------------
function MB = ReadField( Txt, Name )
Tok = regexp( Txt, [Name, ':\s*(\d+)\s*kB'], 'tokens', 'once' );
if( isempty(Tok) )
    MB = NaN;
else
    MB = str2double( Tok{1} ) / 1024;
end
end
