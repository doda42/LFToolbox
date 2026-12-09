% LFTestIsV05.m - True if the toolbox under test is v0.5.x
%
% Usage:
%   IsV05 = LFTestIsV05
%
% Some options changed between v0.5 and v0.6, e.g. file name patterns; tests use this to call each
% version the way its users would.
%
% See also: LFTestRunGroup

% Copyright (c) 2026 Donald G. Dansereau

function IsV05 = LFTestIsV05

IsV05 = strncmp( LFToolboxVersion, 'v0.5', 4 );

end
