% LFTestGroups.m - List of regression test groups, in the order they run
%
% Usage:
%   Groups = LFTestGroups
%
% Groups run in this order because later groups use the outputs of earlier ones, e.g. decoding
% uses the white images processed by the WhiteImages group. Each name corresponds to a function
% Tests/Cases/LFTestGroup<Name>.m.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFTestRunAll, LFTestConfig

% Copyright (c) 2026 Donald G. Dansereau

function Groups = LFTestGroups

Groups = {'FileIO', 'WhiteImages', 'Decode', 'Filters', 'Demos', 'Display', 'Calibration'};

end
