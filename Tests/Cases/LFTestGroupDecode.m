% LFTestGroupDecode.m - Regression tests: decoding lenslet images to 4D light fields
%
% Usage:
%   Results = LFTestGroupDecode( GroupConfig )
%
% Requires the WhiteImages group to have run on the same sample folder. Runs from the sample pack
% folder, as a user would.
%
% Tests:
%   DecodeAll_Default : LFUtilDecodeLytroFolder with no arguments, decoding every F01 and Illum
%                       image in the sample pack with default options. Later groups (filters,
%                       demos) use these decoded light fields.
%   Variants          : one option changed from the default, on F01 IMG_0002 and, at the 'full'
%                       level, Illum Jacaranda: triangulation resampling, no dehex, no square s,t,
%                       double precision, colour correction, and the Simple decoder.
%   Colour variants   : v0.6 decoding options (skipped on v0.5), on F01 IMG_0002 and, at the 'full'
%                       level, Illum Jacaranda: white image normalisation (ColourCompatibility off),
%                       weighted demosaicing and interpolation, early white balance, saturation
%                       correction, no clipping, barycentric and no resampling, hot pixel correction,
%                       and all of the colour options together.
%   LytroDecodeImage  : LFLytroDecodeImage called directly, without saving.
%
% Each variant is saved under its own name, e.g. IMG_0002__Decoded_TriDehex.mat, so variants don't
% overwrite one another or the defaults.
%
% See also: LFTestRunAll, LFTestRecord

% Copyright (c) 2026 Donald G. Dansereau

function Results = LFTestGroupDecode( GroupConfig )

S = GroupConfig.SamplesPath;
PrevDir = cd( S );
Cleanup = onCleanup( @() cd( PrevDir ) );
IsFull = strcmp( GroupConfig.Level, 'full' );

Results = {};

%---Everything, defaults---
Results{end+1} = LFTestRecord( 'DecodeAll_Default', @() DecodeAllDefault( S ) );

%---Variants---
F01 = fullfile( 'Images', 'F01', 'IMG_0002__frame.raw' );
Illum = fullfile( 'Images', 'Illum', 'Jacaranda.lfp' );
Variants = { ...
    'TriDehex',     struct( 'ResampMethod', 'triangulation' ); ...
    'FastNoDehex',  struct( 'DoDehex', false ); ...
    'TriNoDehex',   struct( 'ResampMethod', 'triangulation', 'DoDehex', false ); ...
    'NoSquareST',   struct( 'DoSquareST', false ); ...
    'Double',       struct( 'Precision', 'double' ); ...
    'ColourCorrect', struct( 'OptionalTasks', {{'ColourCorrect'}} ); ...
    'Simple',       struct( 'UseSimpleDecoder', true ); ...
    };
IllumVariants = {'TriDehex', 'ColourCorrect', 'Simple'};

% v0.6 options, skipped on v0.5; all of them run on Illum at the 'full' level
CC = {{'ColourCorrect'}};
ColourVariants = { ...
    'NoColourCompat',   struct( 'ColourCompatibility', false ); ...
    'WeightedDemosaic', struct( 'WeightedDemosaic', true ); ...
    'WeightedInterp',   struct( 'WeightedInterp', true ); ...
    'EarlyWB',          struct( 'EarlyWhiteBalance', true, 'OptionalTasks', CC ); ...
    'CorrectSaturated', struct( 'CorrectSaturated', true, 'OptionalTasks', CC ); ...
    'ClipNone',         struct( 'ClipMode', 'none', 'OptionalTasks', CC ); ...
    'Barycentric',      struct( 'ResampMethod', 'barycentric' ); ...
    'ResampNone',       struct( 'ResampMethod', 'none' ); ...
    'HotPixel',         struct( 'HotPixelCorrect', true ); ...
    'AllColour',        struct( 'ColourCompatibility', false, 'WeightedDemosaic', true, ...
                            'WeightedInterp', true, 'EarlyWhiteBalance', true, ...
                            'CorrectSaturated', true, 'OptionalTasks', CC ); ...
    };

for( i = 1:size(Variants,1) )
    Name = Variants{i,1};
    Opts = Variants{i,2};
    Results{end+1} = LFTestRecord( ['F01_', Name], @() DecodeVariant( S, F01, Name, Opts, GroupConfig ) );
end
if( IsFull )
    for( i = 1:size(Variants,1) )
        Name = Variants{i,1};
        if( ismember( Name, IllumVariants ) )
            Opts = Variants{i,2};
            Results{end+1} = LFTestRecord( ['Illum_', Name], @() DecodeVariant( S, Illum, Name, Opts, GroupConfig ) );
        end
    end
end

for( i = 1:size(ColourVariants,1) )
    Name = ColourVariants{i,1};
    Opts = ColourVariants{i,2};
    Results{end+1} = LFTestRecord( ['F01_', Name], @() DecodeV06Variant( S, F01, Name, Opts, GroupConfig ) );
end
%---Direct call, no saving---
Results{end+1} = LFTestRecord( 'LytroDecodeImage_F01', @() LytroDecodeImage( S, F01 ) );

%---Illum colour variants last: weighted demosaicing needs the most memory, and if the process is
% killed for running out of memory only the tests after it are lost---
if( IsFull )
    IllumOrder = {'NoColourCompat', 'EarlyWB', 'CorrectSaturated', 'ClipNone', 'Barycentric', ...
        'ResampNone', 'HotPixel', 'WeightedInterp', 'WeightedDemosaic', 'AllColour'};
    for( i = 1:length(IllumOrder) )
        Name = IllumOrder{i};
        Opts = ColourVariants{strcmp( ColourVariants(:,1), Name ), 2};
        Results{end+1} = LFTestRecord( ['Illum_', Name], @() DecodeV06Variant( S, Illum, Name, Opts, GroupConfig ) );
    end
end

end

%---------------------------------------------------------------------------------------------------
function Out = DecodeAllDefault( S )
LFUtilDecodeLytroFolder;
Out.Listing = LFTestListFiles( fullfile( S, 'Images' ), true );  % names only: .mat sizes vary with metadata
% Summarise each decoded light field, one at a time to limit memory
Files = dir( fullfile( S, 'Images', '**', '*__Decoded.mat' ) );
for( i = 1:length(Files) )
    Name = regexprep( Files(i).name, '__Decoded\.mat$', '' );
    Name = regexprep( Name, '[^A-Za-z0-9]', '_' );
    Out.(['File_', Name]) = SummariseDecoded( fullfile( Files(i).folder, Files(i).name ) );
end
end

%---------------------------------------------------------------------------------------------------
function Out = DecodeV06Variant( S, InputFile, VariantName, Opts, GroupConfig )
if( LFTestIsV05 )
    LFTestSkip( 'v0.6 decoding option' );
end
Out = DecodeVariant( S, InputFile, VariantName, Opts, GroupConfig );
end

%---------------------------------------------------------------------------------------------------
function Out = DecodeVariant( S, InputFile, VariantName, Opts, GroupConfig )

FileOptions.ForceRedo = true;
if( LFTestIsV05 )
    FileOptions.SaveFnamePattern = ['%s__Decoded_', VariantName, '.mat'];
else
    FileOptions.SaveFnamePattern = ['%s__Decoded_', VariantName];
end
FileOptions.ThumbFnamePattern = ['%s__Decoded_', VariantName, '_Thumb.png'];

DecodeOptions = Opts;
ShimPath = '';
if( isfield( Opts, 'UseSimpleDecoder' ) )
    DecodeOptions = rmfield( DecodeOptions, 'UseSimpleDecoder' );
    ShimPath = MakeSimpleShim( GroupConfig.ScratchPath );
    addpath( ShimPath );
end
try
    LFUtilDecodeLytroFolder( InputFile, FileOptions, DecodeOptions );
catch Err
    if( ~isempty(ShimPath) )
        rmpath( ShimPath );
    end
    rethrow( Err );
end
if( ~isempty(ShimPath) )
    rmpath( ShimPath );
end

[Folder, ~] = fileparts( fullfile( S, InputFile ) );
Files = dir( fullfile( Folder, ['*__Decoded_', VariantName, '.mat'] ) );
if( length(Files) ~= 1 )
    error( 'LFTest:Output', 'Expected one output for %s, found %d', VariantName, length(Files) );
end
Out = SummariseDecoded( fullfile( Folder, Files(1).name ) );
Thumbs = dir( fullfile( Folder, ['*__Decoded_', VariantName, '_Thumb.png'] ) );
if( ~isempty(Thumbs) )
    Out.Thumb = imread( fullfile( Folder, Thumbs(1).name ) );
end

end

%---------------------------------------------------------------------------------------------------
function ShimPath = MakeSimpleShim( Scratch )
% A stand-in LFDecodeLensletImageDirect, first on the path, that forwards to the Simple decoder.
% v0.5 has no option to select the decoder, so this is how the Simple decoder gets exercised
% through the normal pipeline on every version.
ShimPath = fullfile( Scratch, 'SimpleDecoderShim' );
if( ~exist( ShimPath, 'dir' ) )
    mkdir( ShimPath );
end
Fid = fopen( fullfile( ShimPath, 'LFDecodeLensletImageDirect.m' ), 'w' );
fprintf( Fid, '%s\n', ...
    'function [LF, LFWeight, DecodeOptions, DebayerLensletImage] = LFDecodeLensletImageDirect( LensletImage, WhiteImage, LensletGridModel, DecodeOptions )', ...
    '% Test shim: forwards to LFDecodeLensletImageSimple', ...
    '[LF, LFWeight, DecodeOptions, DebayerLensletImage] = LFDecodeLensletImageSimple( LensletImage, WhiteImage, LensletGridModel, DecodeOptions );', ...
    'end' );
fclose( Fid );
end

%---------------------------------------------------------------------------------------------------
function Out = SummariseDecoded( Fname )
% Every variable in the decoded file, plus the list of variable names
Vars = whos( '-file', Fname );
Out.VarNames = sort( {Vars.name} )';
for( i = 1:length(Vars) )
    Loaded = load( Fname, Vars(i).name );
    Out.(Vars(i).name) = Loaded.(Vars(i).name);
end
end

%---------------------------------------------------------------------------------------------------
function Out = LytroDecodeImage( S, InputFile )
[LF, LFMetadata, WhiteImageMetadata, LensletGridModel, DecodeOptions] = LFLytroDecodeImage( InputFile );
Out.LF = LF;
Out.LFMetadata = LFMetadata;
Out.WhiteImageMetadata = WhiteImageMetadata;
Out.LensletGridModel = LensletGridModel;
Out.DecodeOptions = DecodeOptions;
end
