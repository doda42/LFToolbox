% LFTestGroupDemos.m - Regression tests: the toolbox demos, run headless
%
% Usage:
%   Results = LFTestGroupDemos( GroupConfig )
%
% Runs each LFDemo* script from the sample pack folder, with figures invisible, and records the
% image shown in every figure the demo creates, so every intermediate result is covered, not
% just the last. Requires the Decode group to have run on the same sample folder (the demos load
% IMG_0002__Decoded and LorikeetHiding__Decoded). The gantry demo needs Stanford gantry data and
% is skipped when none is configured.
%
% See also: LFTestRunAll, LFTestRecord

% Copyright (c) 2026 Donald G. Dansereau

function Results = LFTestGroupDemos( GroupConfig )

S = GroupConfig.SamplesPath;
PrevDir = cd( S );
Cleanup = onCleanup( @() cd( PrevDir ) );

Results = {};
Results{end+1} = LFTestRecord( 'DemoBasicFiltLytroF01', @() RunDemo( 'LFDemoBasicFiltLytroF01' ) );
if( strcmp( GroupConfig.Level, 'full' ) )
    Results{end+1} = LFTestRecord( 'DemoBasicFiltIllum', @() RunDemo( 'LFDemoBasicFiltIllum' ) );
end
Results{end+1} = LFTestRecord( 'DemoRefocusSuperres', @() RunDemo( 'LFDemoRefocusSuperres' ) );
Results{end+1} = LFTestRecord( 'DemoBasicFiltGantry', @() GantryDemo( GroupConfig ) );

end

%---------------------------------------------------------------------------------------------------
function Out = RunDemo( DemoName )
close all force
RunScript( DemoName );
Out = CollectFigures;
end

%---------------------------------------------------------------------------------------------------
function RunScript( ScriptName )
% Separate function, so the demo's clearvars only clears this workspace
eval( ScriptName );
end

%---------------------------------------------------------------------------------------------------
function Out = CollectFigures
Figs = findall( groot, 'Type', 'figure' );
[~, Order] = sort( [Figs.Number] );
Figs = Figs( Order );
Out = struct;
Out.NumFigures = length( Figs );
for( iFig = 1:length(Figs) )
    Imgs = findall( Figs(iFig), 'Type', 'image' );
    TitleText = {};
    Axes = findall( Figs(iFig), 'Type', 'axes' );
    for( iAx = 1:length(Axes) )
        TitleText{end+1} = char( strjoin( string( Axes(iAx).Title.String ), ' ' ) );
    end
    Out.(sprintf('Fig%02d_Titles', iFig)) = TitleText;
    for( iImg = 1:length(Imgs) )
        Out.(sprintf('Fig%02d_Img%d', iFig, iImg)) = Imgs(iImg).CData;
    end
end
end

%---------------------------------------------------------------------------------------------------
function Out = GantryDemo( GroupConfig )
if( isempty( GroupConfig.GantryPath ) )
    LFTestSkip( 'no gantry data configured (GantryPath)' );
end
PrevDir = cd( GroupConfig.GantryPath );
Cleanup = onCleanup( @() cd( PrevDir ) );
Out = RunDemo( 'LFDemoBasicFiltGantry' );
end
