% LFTestSkip.m - Mark the current regression test as skipped
%
% Usage:
%   LFTestSkip( Reason, ... )
%
% Call from inside a test function when it cannot run, e.g. because optional data is absent.
% Arguments are as for sprintf. LFTestRecord records the test as 'skipped' with this reason.
%
% See also: LFTestRecord

% Copyright (c) 2026 Donald G. Dansereau

function LFTestSkip( Reason, varargin )

error( 'LFTest:Skip', Reason, varargin{:} );

end
