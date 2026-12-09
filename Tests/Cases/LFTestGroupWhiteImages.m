% LFTestGroupWhiteImages.m - Regression tests: white image processing
%
% Usage:
%   Results = LFTestGroupWhiteImages( GroupConfig )
%
% Runs LFUtilProcessWhiteImages on the sample pack's Cameras folder, for both the Lytro F01 and
% Illum, as a user would: from the sample pack folder, with default options except ForceRedo.
% Records the grid models shipped in the sample pack (made by an earlier toolbox version) before
% reprocessing, then the newly fitted grid models and the white image database.
%
% The processed white images are left in place: the Decode group uses them.
%
% See also: LFTestRunAll, LFTestRecord

% Copyright (c) 2026 Donald G. Dansereau

function Results = LFTestGroupWhiteImages( GroupConfig )

S = GroupConfig.SamplesPath;
PrevDir = cd( S );
Cleanup = onCleanup( @() cd( PrevDir ) );

Results = {};
Results{end+1} = LFTestRecord( 'ShippedGridModels', @() ReadGridModels( S ) );
Results{end+1} = LFTestRecord( 'ProcessWhiteImages', @() ProcessWhiteImages( S ) );

end

%---------------------------------------------------------------------------------------------------
function Out = ProcessWhiteImages( S )
LFUtilProcessWhiteImages( [], struct( 'ForceRedo', true ) );
Out = ReadGridModels( S );
Out.Listing = LFTestListFiles( fullfile( S, 'Cameras' ) );

% Database: v0.5 saves a .mat, later versions a .json
DbMat = fullfile( S, 'Cameras', 'WhiteImageDatabase.mat' );
DbJson = fullfile( S, 'Cameras', 'WhiteImageDatabase.json' );
if( exist( DbMat, 'file' ) )
    Out.DatabaseMat = load( DbMat );
end
if( exist( DbJson, 'file' ) )
    Out.DatabaseJson = LFReadMetadata( DbJson );
end
end

%---------------------------------------------------------------------------------------------------
function Out = ReadGridModels( S )
Files = dir( fullfile( S, 'Cameras', '**', '*.grid.json' ) );
Out = struct;
for( i = 1:length(Files) )
    Name = regexprep( Files(i).name, '[^A-Za-z0-9]', '_' );
    Grid = LFReadMetadata( fullfile( Files(i).folder, Files(i).name ) );
    Out.(['Grid_', Name]) = Grid.LensletGridModel;
end
end
