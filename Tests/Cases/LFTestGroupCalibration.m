% LFTestGroupCalibration.m - Regression tests: calibration and rectification
%
% Usage:
%   Results = LFTestGroupCalibration( GroupConfig )
%
% For each calibration set from the palmer2026principals dataset (F01-6.5mm, and at the 'full'
% level B01-16mm), in a working copy, following the documented workflow:
%   WhiteImages : LFUtilProcessWhiteImages on the set's camera
%   Decode      : LFUtilDecodeLytroFolder on the calibration images, defaults
%   Calibrate   : LFUtilCalLensletCam with the set's checkerboard geometry from CalOptions.json
%   Database    : LFUtilProcessCalibrations
%   Rectify     : decode one image with OptionalTasks 'Rectify'
%   DispRectIntrinsics, DispEstPoses, RecenterIntrinsics
% Key numbers (reprojection RMSE, intrinsics, distortion, poses) are recorded separately from the
% full CalInfo, because v0.6 changed the calibration file layout; they are what to compare across
% versions, within tolerance.
%
% The small calibration example (PlenCalSmallExample, F01, 8x6 corners) following the v0.5-era test
% procedure, in the sample pack's camera folder: Small_Decode, Small_Calibrate, Small_Rectify.
%
% Also, using the sample pack after the Decode group has run:
%   SamplePack_RectifyV05Cal : rectify F01 IMG_0002 with the v0.5 calibration shipped in the
%                              sample pack (Cameras/A000424242/CalZoomedOutFixedFoc)
%
% Skipped when PaperDataPath is not configured.
%
% See also: LFTestRunAll, LFTestRecord

% Copyright (c) 2026 Donald G. Dansereau

function Results = LFTestGroupCalibration( GroupConfig )

Results = {};
Results{end+1} = LFTestRecord( 'SamplePack_RectifyV05Cal', @() SamplePackRectify( GroupConfig.SamplesPath ) );

%---Small calibration example, in the sample pack---
SmallPath = fullfile( 'Cameras', 'A000424242', 'PlenCalSmallExample' );
Results{end+1} = LFTestRecord( 'Small_Decode', @() SmallDecode( GroupConfig, SmallPath ) );
Results{end+1} = LFTestRecord( 'Small_Calibrate', @() SmallCalibrate( GroupConfig.SamplesPath, SmallPath ) );
Results{end+1} = LFTestRecord( 'Small_Rectify', @() SmallRectify( GroupConfig.SamplesPath, SmallPath ) );

Sets = {'F01-6.5mm'};
if( strcmp( GroupConfig.Level, 'full' ) )
    Sets{end+1} = 'B01-16mm';
end
for( iSet = 1:length(Sets) )
    Set = Sets{iSet};
    Prefix = regexprep( Set, '[^A-Za-z0-9]', '_' );
    WD = fullfile( GroupConfig.ScratchPath, Prefix );

    Results{end+1} = LFTestRecord( [Prefix, '_Prepare'], @() PrepareSet( GroupConfig.PaperDataPath, Set, WD ) );
    PrevDir = cd( GroupConfig.ScratchPath );
    if( exist( WD, 'dir' ) )
        cd( WD );
    end
    SetPath = fullfile( 'Images', Set );
    Results{end+1} = LFTestRecord( [Prefix, '_WhiteImages'], @() WhiteImages( WD ) );
    Results{end+1} = LFTestRecord( [Prefix, '_Decode'], @() DecodeSet( WD, SetPath ) );
    Results{end+1} = LFTestRecord( [Prefix, '_Calibrate'], @() Calibrate( WD, SetPath ) );
    Results{end+1} = LFTestRecord( [Prefix, '_Database'], @() Database( WD, SetPath ) );
    Results{end+1} = LFTestRecord( [Prefix, '_Rectify'], @() Rectify( WD, SetPath ) );
    Results{end+1} = LFTestRecord( [Prefix, '_DispRectIntrinsics'], @() DispRectIntrinsics( WD ) );
    Results{end+1} = LFTestRecord( [Prefix, '_DispEstPoses'], @() DispEstPoses( SetPath ) );
    Results{end+1} = LFTestRecord( [Prefix, '_RecenterIntrinsics'], @() Recenter( WD, SetPath ) );
    cd( PrevDir );
end

end

%---------------------------------------------------------------------------------------------------
function Out = PrepareSet( PaperDataPath, Set, WD )
if( isempty( PaperDataPath ) )
    LFTestSkip( 'no calibration dataset configured (PaperDataPath)' );
end
CalOptionsFile = LFReadMetadata( fullfile( PaperDataPath, 'RAW', Set, 'CalOptions.json' ) );
% Raw images are linked, metadata copied; outputs land in the working folder, never the dataset
LFTestLinkTree( fullfile( PaperDataPath, 'Cameras', CalOptionsFile.CameraSerial ), ...
    fullfile( WD, 'Cameras', CalOptionsFile.CameraSerial ) );
LFTestLinkTree( fullfile( PaperDataPath, 'RAW', Set ), fullfile( WD, 'Images', Set ) );
copyfile( fullfile( PaperDataPath, 'RAW', Set, 'CalOptions.json' ), WD );
fileattrib( fullfile( WD, 'CalOptions.json' ), '+w' );
Out.CalOptionsFile = CalOptionsFile;
Out.Listing = LFTestListFiles( WD );
end

%---------------------------------------------------------------------------------------------------
function Out = WhiteImages( WD )
RequireSet( WD );
LFUtilProcessWhiteImages( [], struct( 'ForceRedo', true ) );
Files = dir( fullfile( WD, 'Cameras', '**', '*.grid.json' ) );
for( i = 1:length(Files) )
    Grid = LFReadMetadata( fullfile( Files(i).folder, Files(i).name ) );
    Out.(['Grid_', regexprep( Files(i).name, '[^A-Za-z0-9]', '_' )]) = Grid.LensletGridModel;
end
end

%---------------------------------------------------------------------------------------------------
function Out = DecodeSet( WD, SetPath )
RequireSet( WD );
LFUtilDecodeLytroFolder( SetPath );
Out.Listing = LFTestListFiles( fullfile( WD, SetPath ), true );
Decoded = dir( fullfile( WD, SetPath, '*__Decoded.mat' ) );
Loaded = load( fullfile( Decoded(1).folder, Decoded(1).name ), 'LF' );
Out.FirstLF = Loaded.LF;
end

%---------------------------------------------------------------------------------------------------
function Out = Calibrate( WD, SetPath )
RequireSet( WD );
SetOptions = LFReadMetadata( fullfile( WD, 'CalOptions.json' ) );
CalOptions.ExpectedCheckerSize = SetOptions.ExpectedCheckerSize(:)';
CalOptions.ExpectedCheckerSpacing_m = SetOptions.ExpectedCheckerSpacing_m(:)';
LFUtilCalLensletCam( SetPath, CalOptions );
CalInfo = LFReadMetadata( fullfile( WD, SetPath, 'CalInfo.json' ) );
Out.KeyNumbers = KeyNumbers( CalInfo );
Out.CalInfo = CalInfo;
Out.Listing = LFTestListFiles( fullfile( WD, SetPath ), true );
end

%---------------------------------------------------------------------------------------------------
function K = KeyNumbers( CalInfo )
% The quantities to compare across versions, wherever each version stores them
K = struct;
if( isfield( CalInfo, 'ReprojectionError' ) )
    K.RMSE = CalInfo.ReprojectionError.RMSE;
    K.SSE = CalInfo.ReprojectionError.SSE;
end
if( isfield( CalInfo, 'EstCamPosesV' ) )
    K.EstCamPosesV = CalInfo.EstCamPosesV;
    K.NumPoses = size( CalInfo.EstCamPosesV, 1 );
end
Model = CalInfo;
if( isfield( CalInfo, 'CameraModel' ) )
    Model = CalInfo.CameraModel;
end
if( isfield( Model, 'EstCamIntrinsicsH' ) )
    K.EstCamIntrinsicsH = Model.EstCamIntrinsicsH;
end
if( isfield( Model, 'EstCamDistortionV' ) )
    K.EstCamDistortionV = Model.EstCamDistortionV;
end
end

%---------------------------------------------------------------------------------------------------
function Out = Database( WD, SetPath )
RequireSet( WD );
LFUtilProcessCalibrations( SetPath );
Out.Listing = LFTestListFiles( fullfile( WD, SetPath ), true );
DbMat = dir( fullfile( WD, SetPath, 'CalibrationDatabase*.mat' ) );
DbJson = dir( fullfile( WD, SetPath, 'CalibrationDatabase*.json' ) );
if( ~isempty( DbMat ) )
    Out.DatabaseMat = load( fullfile( DbMat(1).folder, DbMat(1).name ) );
end
if( ~isempty( DbJson ) )
    Out.DatabaseJson = LFReadMetadata( fullfile( DbJson(1).folder, DbJson(1).name ) );
end
end

%---------------------------------------------------------------------------------------------------
function Out = Rectify( WD, SetPath )
% Rectify a copy of the first calibration image, using the calibration just made
RequireSet( WD );
Imgs = [dir( fullfile( WD, SetPath, '*.LFR' ) ); dir( fullfile( WD, SetPath, '*.lfr' ) )];
RectDir = fullfile( WD, 'RectTest' );
mkdir( RectDir );
copyfile( fullfile( Imgs(1).folder, Imgs(1).name ), RectDir );
DecodeOptions.OptionalTasks = {'Rectify'};
RectOptions = RectDatabaseOptions( SetPath );
LFUtilDecodeLytroFolder( 'RectTest', [], DecodeOptions, RectOptions );
Decoded = dir( fullfile( RectDir, '*__Decoded.mat' ) );
Out = load( fullfile( Decoded(1).folder, Decoded(1).name ) );
end

%---------------------------------------------------------------------------------------------------
function RectOptions = RectDatabaseOptions( SetPath )
% Where the calibration database is: v0.5 takes a file name, later versions a path and file name
if( LFTestIsV05 )
    RectOptions.CalibrationDatabaseFname = fullfile( SetPath, 'CalibrationDatabase.mat' );
else
    RectOptions.CalibrationDatabasePath = SetPath;
end
end

%---------------------------------------------------------------------------------------------------
function Out = DispRectIntrinsics( WD )
RequireSet( WD );
Decoded = dir( fullfile( WD, 'RectTest', '*__Decoded.mat' ) );
if( isempty( Decoded ) )
    error( 'LFTest:Input', 'No rectified light field from the Rectify test' );
end
Loaded = load( fullfile( Decoded(1).folder, Decoded(1).name ), 'LF', 'LFMetadata', 'RectOptions' );
[Out.RectOptions, Out.LF] = LFCalDispRectIntrinsics( Loaded.LF, Loaded.LFMetadata, Loaded.RectOptions );
end

%---------------------------------------------------------------------------------------------------
function Out = DispEstPoses( SetPath )
if( LFTestIsV05 )
    LFCalDispEstPoses( SetPath );
else
    LFCalDispEstPoses( struct( 'WorkingPath', SetPath ) );  % v0.6 takes FileOptions
end
Out.Ran = true;
end

%---------------------------------------------------------------------------------------------------
function Out = Recenter( WD, SetPath )
RequireSet( WD );
CalInfo = LFReadMetadata( fullfile( WD, SetPath, 'CalInfo.json' ) );
K = KeyNumbers( CalInfo );
Decoded = dir( fullfile( WD, SetPath, '*__Decoded.mat' ) );
Loaded = load( fullfile( Decoded(1).folder, Decoded(1).name ), 'LF' );
Out.H = LFRecenterIntrinsics( K.EstCamIntrinsicsH, size( Loaded.LF ) );
end

%---------------------------------------------------------------------------------------------------
function Out = SamplePackRectify( S )
% Rectify with the v0.5 calibration shipped in the sample pack, using default database locations
PrevDir = cd( S );
Cleanup = onCleanup( @() cd( PrevDir ) );
if( isempty( dir( fullfile( 'Cameras', 'WhiteImageDatabase.*' ) ) ) )
    LFUtilProcessWhiteImages;  % when run without the WhiteImages group
end
LFUtilProcessCalibrations;
FileOptions.ForceRedo = true;
if( LFTestIsV05 )
    FileOptions.SaveFnamePattern = '%s__Decoded_RectV05Cal.mat';
else
    FileOptions.SaveFnamePattern = '%s__Decoded_RectV05Cal';
end
FileOptions.ThumbFnamePattern = '%s__Decoded_RectV05Cal_Thumb.png';
LFUtilDecodeLytroFolder( fullfile( 'Images', 'F01', 'IMG_0002__frame.raw' ), FileOptions, struct( 'OptionalTasks', {{'Rectify'}} ) );
Decoded = dir( fullfile( S, 'Images', 'F01', '*__Decoded_RectV05Cal.mat' ) );
Out = load( fullfile( Decoded(1).folder, Decoded(1).name ) );
end

%---------------------------------------------------------------------------------------------------
function Out = SmallDecode( GroupConfig, SmallPath )
if( isempty( GroupConfig.CalSmallExamplePath ) )
    LFTestSkip( 'small calibration example not configured (CalSmallExamplePath)' );
end
S = GroupConfig.SamplesPath;
PrevDir = cd( S );
Cleanup = onCleanup( @() cd( PrevDir ) );
LFTestLinkTree( fullfile( GroupConfig.CalSmallExamplePath, '01' ), fullfile( S, SmallPath, '01' ) );
if( isempty( dir( fullfile( 'Cameras', 'WhiteImageDatabase.*' ) ) ) )
    LFUtilProcessWhiteImages;  % when run without the WhiteImages group
end
LFUtilDecodeLytroFolder( SmallPath );
Out.Listing = LFTestListFiles( fullfile( S, SmallPath ), true );
Decoded = dir( fullfile( S, SmallPath, '**', '*__Decoded.mat' ) );
Loaded = load( fullfile( Decoded(1).folder, Decoded(1).name ), 'LF' );
Out.FirstLF = Loaded.LF;
end

%---------------------------------------------------------------------------------------------------
function Out = SmallCalibrate( S, SmallPath )
RequireSet( fullfile( S, SmallPath ) );
PrevDir = cd( S );
Cleanup = onCleanup( @() cd( PrevDir ) );
CalOptions.ExpectedCheckerSize = [8, 6];
CalOptions.ExpectedCheckerSpacing_m = 1e-3 * [35.1, 35.0];
LFUtilCalLensletCam( SmallPath, CalOptions );
CalInfo = LFReadMetadata( fullfile( S, SmallPath, 'CalInfo.json' ) );
Out.KeyNumbers = KeyNumbers( CalInfo );
Out.CalInfo = CalInfo;
Out.Listing = LFTestListFiles( fullfile( S, SmallPath ), true );
end

%---------------------------------------------------------------------------------------------------
function Out = SmallRectify( S, SmallPath )
% As in the v0.5 test procedure: rebuild the calibration database, then decode and rectify one of
% the calibration images from a separate folder
RequireSet( fullfile( S, SmallPath ) );
PrevDir = cd( S );
Cleanup = onCleanup( @() cd( PrevDir ) );
RectDir = fullfile( 'Images', 'PlenCalSmallExample', '01' );
mkdir( RectDir );
copyfile( fullfile( SmallPath, '01', 'IMG_0003__frame*' ), RectDir );
LFUtilProcessCalibrations;
LFUtilDecodeLytroFolder( fullfile( 'Images', 'PlenCalSmallExample' ), [], struct( 'OptionalTasks', {{'Rectify'}} ) );
Decoded = dir( fullfile( S, RectDir, '*__Decoded.mat' ) );
Out = load( fullfile( Decoded(1).folder, Decoded(1).name ) );
end

%---------------------------------------------------------------------------------------------------
function RequireSet( WD )
if( ~exist( WD, 'dir' ) )
    LFTestSkip( 'calibration set not prepared' );
end
end
