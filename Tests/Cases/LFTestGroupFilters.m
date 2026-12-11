% LFTestGroupFilters.m - Regression tests: filters, filter shapes, colour and contrast functions
%
% Usage:
%   Results = LFTestGroupFilters( GroupConfig )
%
% Calls each filtering function directly with fixed parameters on a synthetic light field (see
% LFTestSyntheticLF), so results don't depend on decoding:
%   LFBuild2DFreqLine / Fan, LFBuild4DFreqPlane / Hyperfan / DualFan / Hypercone, with default
%   and alternative options; LFFilt2DFFT, LFFilt4DFFT; LFFiltShiftSum with each flatten method,
%   super-resolution and masking; LFHistEqualize; LFColourCorrect.
%
% See also: LFTestRunAll, LFTestSyntheticLF

% Copyright (c) 2026 Donald G. Dansereau

function Results = LFTestGroupFilters( GroupConfig )

LF = LFTestSyntheticLF;
LFSize = size( LF );
PadSize = LFSize(1:4) + [0, 0, 16, 16];
Slope1 = 1;
Slope2 = -0.5;
BW = 0.04;

Results = {};

%---Filter shapes---
Results{end+1} = LFTestRecord( 'Build2DFreqLine', @() struct( ...
    'Default', LFBuild2DFreqLine( PadSize([1,3]), Slope1, BW ), ...
    'Butter', LFBuild2DFreqLine( PadSize([1,3]), Slope1, BW, struct('Rolloff', 'Butter') ) ) );
Results{end+1} = LFTestRecord( 'Build2DFreqFan', @() struct( ...
    'Default', LFBuild2DFreqFan( PadSize([1,3]), Slope1, Slope2, BW ) ) );
Results{end+1} = LFTestRecord( 'Build4DFreqPlane', @() struct( ...
    'Default', LFBuild4DFreqPlane( PadSize, Slope1, BW ), ...
    'Butter', LFBuild4DFreqPlane( PadSize, Slope1, BW, struct('Rolloff', 'Butter') ) ) );
Results{end+1} = LFTestRecord( 'Build4DFreqHyperfan', @() struct( ...
    'Default', LFBuild4DFreqHyperfan( PadSize, Slope1, Slope2, BW ) ) );
Results{end+1} = LFTestRecord( 'Build4DFreqDualFan', @() struct( ...
    'Default', LFBuild4DFreqDualFan( PadSize, Slope1, Slope2, BW ) ) );
Results{end+1} = LFTestRecord( 'Build4DFreqHypercone', @() struct( ...
    'Rotated', LFBuild4DFreqHypercone( PadSize, BW ), ...
    'Direct', LFBuild4DFreqHypercone( PadSize, BW, struct('HyperconeMethod', 'Direct') ) ) );

%---Applying filters---
Results{end+1} = LFTestRecord( 'Filt2DFFT', @() Filt2D( LF, PadSize, Slope1, BW ) );
Results{end+1} = LFTestRecord( 'Filt4DFFT_Plane', @() Filt4D( LF, LFBuild4DFreqPlane( PadSize, Slope1, BW ) ) );
Results{end+1} = LFTestRecord( 'Filt4DFFT_Hyperfan', @() Filt4D( LF, LFBuild4DFreqHyperfan( PadSize, Slope1, Slope2, BW ) ) );

%---Shift-sum---
Results{end+1} = LFTestRecord( 'FiltShiftSum_Default', @() ShiftSum( LF, Slope1, struct ) );
Results{end+1} = LFTestRecord( 'FiltShiftSum_Max', @() ShiftSum( LF, Slope1, struct('FlattenMethod', 'max') ) );
Results{end+1} = LFTestRecord( 'FiltShiftSum_Median', @() ShiftSum( LF, Slope1, struct('FlattenMethod', 'median') ) );
Results{end+1} = LFTestRecord( 'FiltShiftSum_Superres', @() ShiftSum( LF, Slope2, struct('UpsampRate', 3, 'InterpMethod', 'cubic') ) );
LFW = cat( 5, LF, ones( size(LF,1), size(LF,2), size(LF,3), size(LF,4), 'like', LF ) );  % masking needs a weight channel
Results{end+1} = LFTestRecord( 'FiltShiftSum_Mask', @() ShiftSum( LFW, Slope1, struct('Mask', true) ) );
Results{end+1} = LFTestRecord( 'FiltShiftSum_MedianMask', @() ShiftSum( LFW, Slope1, struct('FlattenMethod', 'median', 'Mask', true) ) );
% Normalize does not apply to median; v0.6 ignores it with a warning, earlier versions divided by the blue channel
Results{end+1} = LFTestRecord( 'FiltShiftSum_MedianNormalize', @() ShiftSum( LFW, Slope1, struct('FlattenMethod', 'median', 'Normalize', true) ) );

%---Contrast and colour---
Results{end+1} = LFTestRecord( 'HistEqualize', @() HistEq( LF ) );
Results{end+1} = LFTestRecord( 'ColourCorrect', @() struct( ...
    'LF', LFColourCorrect( LF, [1.2, -0.1, -0.1; -0.1, 1.2, -0.1; -0.1, -0.1, 1.2], [1.1, 1, 0.9], 0.8 ) ) );

end

%---------------------------------------------------------------------------------------------------
function Out = Filt2D( LF, PadSize, Slope, BW )
Htv = LFBuild2DFreqLine( PadSize([1,3]), Slope, BW );
[Out.TV, Out.TVOptions] = LFFilt2DFFT( LF, Htv, [1,3] );
Hsu = LFBuild2DFreqLine( PadSize([2,4]), Slope, BW );
[Out.TVSU, Out.TVSUOptions] = LFFilt2DFFT( Out.TV, Hsu, [2,4] );
end

%---------------------------------------------------------------------------------------------------
function Out = Filt4D( LF, H )
[Out.LF, Out.Options] = LFFilt4DFFT( LF, H );
end

%---------------------------------------------------------------------------------------------------
function Out = ShiftSum( LF, Slope, FiltOptions )
[Out.Img, Out.Options, Out.LFShifted] = LFFiltShiftSum( LF, Slope, FiltOptions );
end

%---------------------------------------------------------------------------------------------------
function Out = HistEq( LF )
[Out.Default, Out.Lower, Out.Upper] = LFHistEqualize( LF );
Out.Cutoff2 = LFHistEqualize( LF, 2 );
end
