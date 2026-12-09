% LFTestGroupDisplay.m - Regression tests: display functions, headless
%
% Usage:
%   Results = LFTestGroupDisplay( GroupConfig )
%
% Calls each LFDisp* function and LFFigure on the synthetic light field (LFTestSyntheticLF) with
% figures invisible. Functions that return images have those recorded; the rest pass if they run
% without error. Animated displays are limited to one cycle, and the interactive LFDispMousePan
% is only opened and closed.
%
% See also: LFTestRunAll, LFTestSyntheticLF

% Copyright (c) 2026 Donald G. Dansereau

function Results = LFTestGroupDisplay( GroupConfig )

LF = LFTestSyntheticLF;
Results = {};

Results{end+1} = LFTestRecord( 'Figure', @() struct( 'Number', get( LFFigure(7), 'Number' ) ) );
Results{end+1} = LFTestRecord( 'Disp', @() DispOut( LF ) );
Results{end+1} = LFTestRecord( 'DispTiles', @() TilesOut( LF ) );
Results{end+1} = LFTestRecord( 'DispTilesSubfigs', @() NoOut( @() LFDispTilesSubfigs( LF ) ) );
Results{end+1} = LFTestRecord( 'DispProj', @() ProjOut( LF ) );
Results{end+1} = LFTestRecord( 'DispProjSubfigs', @() NoOut( @() LFDispProjSubfigs( LF ) ) );
Results{end+1} = LFTestRecord( 'DispMousePan', @() NoOut( @() LFDispMousePan( LF ) ) );
Results{end+1} = LFTestRecord( 'DispVidCirc', @() NoOut( @() LFDispVidCirc( LF, struct('NumCycles', 1, 'FrameDelay', 0) ) ) );
Results{end+1} = LFTestRecord( 'DispLawnmower', @() NoOut( @() LFDispLawnmower( LF, struct('NumCycles', 1, 'FrameDelay', 0) ) ) );

end

%---------------------------------------------------------------------------------------------------
function Out = DispOut( LF )
Out.Img = LFDisp( LF );  % the weight output is only set for light fields with a weight channel
Out.Renormalized = LFDisp( LF, true );
end

%---------------------------------------------------------------------------------------------------
function Out = TilesOut( LF )
Out.STUV = LFDispTiles( LF );
Out.UVST = LFDispTiles( LF, 'uvst' );
end

%---------------------------------------------------------------------------------------------------
function Out = ProjOut( LF )
Out.Default = LFDispProj( LF );
Out.SU = LFDispProj( LF, 2, 4 );
end

%---------------------------------------------------------------------------------------------------
function Out = NoOut( Fn )
Fn();
Out.Ran = true;
end
