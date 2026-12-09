% REGRESSION-TEST PATCH, used only by the regression tests when testing v0.5; not part of v0.5.
% struct2array was removed from recent Matlab releases; v0.5 rectification
% (LFUtilDecodeLytroFolder) uses it to compare calibration database entries. This stands in for it:
% the struct's fields, concatenated into a row.

function A = struct2array( S )
C = struct2cell( S(:) );
A = [C{:}];
end
