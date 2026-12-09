% LFTestGroupFileIO.m - Regression tests: reading and writing files
%
% Usage:
%   Results = LFTestGroupFileIO( GroupConfig )
%
% Covers LFReadLFP, LFReadRaw, LFReadMetadata / LFWriteMetadata, LFReadESLF / LFWriteESLF,
% LFFindFilesRecursive, LFUtilExtractLFPThumbs, and, when their data is configured,
% LFReadGantryArray and LFUtilUnpackLytroArchive. Uses the v0.5 sample pack. Written against the
% v0.5 API so the same tests run on every toolbox version.
%
% See also: LFTestRunAll, LFTestRecord

% Copyright (c) 2026 Donald G. Dansereau

function Results = LFTestGroupFileIO( GroupConfig )

S = GroupConfig.SamplesPath;
Scratch = GroupConfig.ScratchPath;
Results = {};

Results{end+1} = LFTestRecord( 'ReadLFP_IllumJacaranda', @() ReadLFP( fullfile(S, 'Images', 'Illum', 'Jacaranda.lfp') ) );
Results{end+1} = LFTestRecord( 'ReadRaw_F01Frame', @() ReadRawF01( fullfile(S, 'Images', 'F01', 'IMG_0001__frame.raw') ) );
Results{end+1} = LFTestRecord( 'ReadRaw_F01WhiteImage', ...
    @() struct( 'Img', LFReadRaw( fullfile(S, 'Cameras', 'A000424242', 'WhiteImages', 'data.C.3__C__T1CALIB__MOD_0059.RAW') ) ) );
Results{end+1} = LFTestRecord( 'ReadMetadata_F01Frame', ...
    @() struct( 'Metadata', LFReadMetadata( fullfile(S, 'Images', 'F01', 'IMG_0001__frame_metadata.json') ) ) );
Results{end+1} = LFTestRecord( 'ReadMetadata_v05CalInfo', ...
    @() struct( 'CalInfo', LFReadMetadata( fullfile(S, 'Cameras', 'A000424242', 'CalZoomedOutFixedFoc', 'CalInfo.json') ) ) );
Results{end+1} = LFTestRecord( 'MetadataRoundTrip', @() MetadataRoundTrip( S, Scratch ) );
Results{end+1} = LFTestRecord( 'ReadESLF_Plant', @() struct( 'LF', LFReadESLF( fullfile(S, 'Images', 'ESLF', 'Plant.eslf.jpg') ) ) );
Results{end+1} = LFTestRecord( 'ESLFRoundTrip', @() ESLFRoundTrip( S, Scratch ) );
Results{end+1} = LFTestRecord( 'FindFilesRecursive', @() FindFiles( S ) );
Results{end+1} = LFTestRecord( 'ExtractLFPThumbs', @() ExtractThumbs( S, Scratch ) );
Results{end+1} = LFTestRecord( 'ReadGantryArray', @() ReadGantry( GroupConfig ) );
Results{end+1} = LFTestRecord( 'UnpackLytroArchive', @() UnpackArchive( GroupConfig, Scratch ) );

end

%---------------------------------------------------------------------------------------------------
function Out = ReadLFP( Fname )
[LFP, ExtraSections] = LFReadLFP( Fname );
Out.RawImg = LFP.RawImg;
Out.Metadata = LFP.Metadata;
Out.Fields = sort( fieldnames( LFP ) );
Out.NumExtraSections = numel( ExtraSections );
end

%---------------------------------------------------------------------------------------------------
function Out = ReadRawF01( Fname )
Out.Default = LFReadRaw( Fname );
Out.Explicit = LFReadRaw( Fname, '12bit', [3280,3280] );
end

%---------------------------------------------------------------------------------------------------
function Out = MetadataRoundTrip( S, Scratch )
Orig = LFReadMetadata( fullfile(S, 'Cameras', 'A000424242', 'CalZoomedOutFixedFoc', 'CalInfo.json') );
Fname = fullfile( Scratch, 'CalInfo_roundtrip.json' );
LFWriteMetadata( Fname, Orig );
Back = LFReadMetadata( Fname );
Out.Back = Back;
Out.IsEqual = isequaln( Orig, Back );
Out.FileText = fileread( Fname );
end

%---------------------------------------------------------------------------------------------------
function Out = ESLFRoundTrip( S, Scratch )
LF = LFReadESLF( fullfile(S, 'Images', 'ESLF', 'Plant.eslf.jpg') );
Fname = fullfile( Scratch, 'Plant_roundtrip.eslf.png' );
LFWriteESLF( LF, Fname );
Back = LFReadESLF( Fname );
Out.Back = Back;
Out.SizeEqual = isequal( size(LF), size(Back) );
if( Out.SizeEqual )
    Out.MaxAbsDiff = max( abs( double(LF(:)) - double(Back(:)) ) );
end
end

%---------------------------------------------------------------------------------------------------
function Out = FindFiles( S )
% Patterns follow the v0.5 test procedure; paths are relative to the sample pack
PrevDir = cd( S );
Cleanup = onCleanup( @() cd( PrevDir ) );
Patterns = { ...
    {'Images'}, ...
    {'*.json'}, ...
    {{'*.lfp','*.raw'}}, ...
    {{'*.lfp','*.raw'}, [], 'Images'}, ...
    {{'Images','*.lfp','*.raw'}}, ...
    {'Images/F01/*.raw'}, ...
    {'Images/Illum/Jacaranda.lfp'}, ...
    {'Jacaranda.lfp'}, ...
    {'Cameras/A000424242/WhiteImages/data.C.3__C__T1CALIB__MOD_0061.TXT'}, ...
    };
for( i = 1:length(Patterns) )
    Args = Patterns{i};
    [Files, BasePath] = LFFindFilesRecursive( Args{:} );
    Out.(sprintf('Pattern%02d_Files', i)) = sort( Files(:) );
    Out.(sprintf('Pattern%02d_BasePath', i)) = strrep( BasePath, S, '<Samples>' );
end
end

%---------------------------------------------------------------------------------------------------
function Out = ExtractThumbs( S, Scratch )
% Works on a copy so thumbnails don't appear in the shared sample folder used by later groups
Dest = fullfile( Scratch, 'Illum' );
mkdir( Dest );
copyfile( fullfile(S, 'Images', 'Illum', 'Jacaranda.lfp'), Dest );
Before = LFTestListFiles( Dest );
LFUtilExtractLFPThumbs( Dest );
Out.Before = Before;
Out.After = LFTestListFiles( Dest );
% Checksums and header check rather than imread, so a corrupt thumbnail is recorded, not an error
% (v0.5 on Matlab R2025b writes UTF-8-encoded bytes, giving files that are not valid JPEGs)
Thumbs = dir( fullfile( Dest, '*.jpg' ) );
Out.ThumbSha256 = cell( length(Thumbs), 1 );
Out.ThumbIsJpeg = false( length(Thumbs), 1 );
for( i = 1:length(Thumbs) )
    Fname = fullfile( Dest, Thumbs(i).name );
    Out.ThumbSha256{i} = LFTestSha256File( Fname );
    Fid = fopen( Fname, 'r' );
    Header = fread( Fid, 2, '*uint8' );
    fclose( Fid );
    Out.ThumbIsJpeg(i) = isequal( Header(:)', uint8([255, 216]) );
end
end

%---------------------------------------------------------------------------------------------------
function Out = ReadGantry( GroupConfig )
if( isempty( GroupConfig.GantryPath ) )
    LFTestSkip( 'no gantry data configured (GantryPath)' );
end
LF = LFReadGantryArray( fullfile( GroupConfig.GantryPath, 'LegoKnights', 'rectified' ), struct('UVLimit', 256) );
Out.LF = LF;
end

%---------------------------------------------------------------------------------------------------
function Out = UnpackArchive( GroupConfig, Scratch )
if( isempty( GroupConfig.LytroArchivePath ) )
    LFTestSkip( 'no Lytro camera archive configured (LytroArchivePath)' );
end
Dest = fullfile( Scratch, 'Archive' );
copyfile( GroupConfig.LytroArchivePath, Dest );
LFUtilUnpackLytroArchive( Dest );
Out.Files = LFTestListFiles( Dest );
end
