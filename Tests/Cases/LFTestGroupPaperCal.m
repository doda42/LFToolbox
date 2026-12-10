% LFTestGroupPaperCal.m - Regression tests: the calibration methods compared in the paper
%
% Usage:
%   Results = LFTestGroupPaperCal( GroupConfig )
%
% Not in the default group list, run it by name, e.g.
%   LFTestRunAll( struct( 'Groups', {{'PaperCal'}}, 'AddonPaths', {{'/path/to/PC/addon'}} ) )
%
% Runs each method on each calibration set the way the paper's runner does: white images, decode,
% calibrate, evaluate poses against the robot arm, rectify one image. Methods:
%   HD    : HDirect camera model, 2DNoBias distortion, standard grid model and decode
%   TL    : ThinLens camera model, 2DNoBias distortion, standard grid model and decode
%   PC-RT : PupilCentric camera model, 2DRadTanCen distortion, projective grid model and decode
%   PC-4D : PupilCentric camera model, 4DComplex distortion, projective grid model and decode
% PC calibration settings follow the PC add-on's CalibrateCamera example.
%
% The set list is GroupConfig.PaperSets, default F01-6.5mm, plus B01-16mm at the 'full' level; with
% all five sets this is the paper's Table 2. Methods are GroupConfig.PaperMethods.
%
% Tests for each set, prefixed with the set name:
%   Prepare                  : link the raw images and white images from the dataset
%   WhiteImages_Std / _PC    : process white images with the standard / projective grid model
%   Decode_Std / _PC         : decode the calibration images
% and for each method, prefixed with the set and method names:
%   Calibrate                : calibrate; key numbers and the full calibration info
%   PoseEval                 : calibrated poses vs arm poses; skipped if LFCalEvalPoses isn't on
%                              the path
%   Rectify                  : rectify the first calibration image
%
% Skipped when PaperDataPath is not configured, on toolboxes without modular calibration (v0.5), and
% for PC methods when the PC add-on isn't on the path (see AddonPaths in LFTestConfig).
%
% See also: LFTestRunAll, LFTestGroupCalibration, LFTestCalKeyNumbers

% Copyright (c) 2026 Donald G. Dansereau

function Results = LFTestGroupPaperCal( GroupConfig )

if( ~isempty( GroupConfig.PaperSets ) )
    Sets = cellstr( GroupConfig.PaperSets );
else
    Sets = {'F01-6.5mm'};
    if( strcmp( GroupConfig.Level, 'full' ) )
        Sets{end+1} = 'B01-16mm';
    end
end
Methods = cellstr( GroupConfig.PaperMethods );

Results = {};
for( iSet = 1:length(Sets) )
    Set = Sets{iSet};
    P = regexprep( Set, '[^A-Za-z0-9]', '_' );
    WD = fullfile( GroupConfig.ScratchPath, P );
    PrevDir = cd( GroupConfig.ScratchPath );

    Results{end+1} = LFTestRecord( [P, '_Prepare'], @() PrepareSet( GroupConfig.PaperDataPath, Set, WD ) );
    if( exist( WD, 'dir' ) )
        cd( WD );
    end
    Pipelines = unique( cellfun( @MethodPipeline, Methods, 'UniformOutput', false ) );
    for( iPipe = 1:length(Pipelines) )
        Pipe = Pipelines{iPipe};
        Results{end+1} = LFTestRecord( [P, '_WhiteImages_', Pipe], @() WhiteImages( WD, Pipe ) );
        Results{end+1} = LFTestRecord( [P, '_Decode_', Pipe], @() DecodeSet( WD, Set, Pipe ) );
    end
    for( iMethod = 1:length(Methods) )
        M = Methods{iMethod};
        MP = [P, '_', regexprep( M, '[^A-Za-z0-9]', '' )];
        Results{end+1} = LFTestRecord( [MP, '_Calibrate'], @() Calibrate( WD, Set, M, GroupConfig.PaperCalOptions ) );
        Results{end+1} = LFTestRecord( [MP, '_PoseEval'], @() PoseEval( WD, Set, M ) );
        Results{end+1} = LFTestRecord( [MP, '_Rectify'], @() Rectify( WD, Set, M ) );
    end
    cd( PrevDir );
end

end

%---------------------------------------------------------------------------------------------------
function Pipe = MethodPipeline( Method )
if( startsWith( Method, 'PC' ) )
    Pipe = 'PC';
else
    Pipe = 'Std';
end
end

%---------------------------------------------------------------------------------------------------
function CalOptions = SetupMethod( Method, CalOptions )
% Camera and distortion models as in the paper's runner. PC methods also take the calibration
% settings from the PC add-on's CalibrateCamera example; the settings used for the paper's numbers
% are not recorded
if( startsWith( Method, 'PC' ) )
    CalOptions.LensletBorderSize = 2;
    CalOptions.OptMaxIterations = 50;
    CalOptions.Fn_PerObsError = 'ObsError_PtRay_Normalized';
    CalOptions.OptTolX = 1e-5;
end
switch( Method )
    case 'HD'
        CalOptions = LFSetupCalModel( 'HDirect', '2DNoBias', CalOptions );
    case 'TL'
        CalOptions = LFSetupCalModel( 'ThinLens', '2DNoBias', CalOptions );
    case 'PC-RT'
        CalOptions = SetupPC( '2DRadTanCen', CalOptions );
    case 'PC-4D'
        CalOptions = SetupPC( '4DComplex', CalOptions );
    otherwise
        error( 'LFTest:Input', 'Unknown method %s', Method );
end
end

%---------------------------------------------------------------------------------------------------
function RequireMethod( WD, Method )
RequireSet( WD );
if( LFTestIsV05 || ~exist( 'LFSetupCalModel', 'file' ) )
    LFTestSkip( 'no modular calibration in this toolbox' );
end
if( strcmp( MethodPipeline( Method ), 'PC' ) && ~exist( 'PC_CalInit', 'file' ) )
    LFTestSkip( 'no PC model: not in this toolbox and the PC add-on is not on the path' );
end
end

%---------------------------------------------------------------------------------------------------
% PC through the add-on's PCSetupCalModel, or through LFSetupCalModel once PC is part of the toolbox
function CalOptions = SetupPC( DistortionModel, CalOptions )
if( exist( 'PCSetupCalModel', 'file' ) )
    CalOptions = PCSetupCalModel( 'PupilCentric', DistortionModel, CalOptions );
else
    CalOptions = LFSetupCalModel( 'PupilCentric', DistortionModel, CalOptions );
end
end

%---------------------------------------------------------------------------------------------------
function RequireSet( WD )
if( ~exist( fullfile( WD, 'CalOptions.json' ), 'file' ) )
    LFTestSkip( 'calibration set not prepared' );
end
end

%---------------------------------------------------------------------------------------------------
function P = Paths( WD, Set, Pipe, Method )
% The runner's layout, inside the working folder
CalOptionsFile = LFReadMetadata( fullfile( WD, 'CalOptions.json' ) );
P.Raw = fullfile( WD, 'RAW', Set );
P.WhiteIn = fullfile( WD, 'Cameras', CalOptionsFile.CameraSerial );
Suffix = struct( 'Std', '', 'PC', 'PC' );
P.WhiteProc = fullfile( WD, 'Cameras', [CalOptionsFile.CameraSerial, '_Proc', Suffix.(Pipe)] );
P.Decoded = fullfile( WD, ['Decoded', Suffix.(Pipe)], Set );
if( exist( 'Method', 'var' ) )
    P.Cal = fullfile( WD, ['Cal_', Method], Set );
    P.Rect = fullfile( WD, ['Rectified_', Method], Set );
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
LFTestLinkTree( fullfile( PaperDataPath, 'RAW', Set ), fullfile( WD, 'RAW', Set ) );
copyfile( fullfile( PaperDataPath, 'RAW', Set, 'CalOptions.json' ), WD );
fileattrib( fullfile( WD, 'CalOptions.json' ), '+w' );
Out.CalOptionsFile = CalOptionsFile;
Out.Listing = LFTestListFiles( WD, true );
end

%---------------------------------------------------------------------------------------------------
function GridModelOptions = GridOptions( Pipe )
GridModelOptions = [];
if( strcmp( Pipe, 'PC' ) )
    GridModelOptions.Fn_GridFitter = 'LFBuildProjLensletGridModel';
    GridModelOptions.Fn_GridBuilder = 'LFBuildProjHexGrid';
    GridModelOptions.XPmethod = 'singleGradient';
end
end

%---------------------------------------------------------------------------------------------------
function Out = WhiteImages( WD, Pipe )
if( strcmp( Pipe, 'PC' ) )
    RequireMethod( WD, 'PC-4D' );
else
    RequireMethod( WD, 'TL' );
end
P = Paths( WD, '', Pipe );
FileOptions.OutputPath = P.WhiteProc;
LFUtilProcessWhiteImages( P.WhiteIn, FileOptions, GridOptions( Pipe ) );
Files = dir( fullfile( P.WhiteProc, '**', '*.grid.json' ) );
for( i = 1:length(Files) )
    Grid = LFReadMetadata( fullfile( Files(i).folder, Files(i).name ) );
    Out.(['Grid_', regexprep( Files(i).name, '[^A-Za-z0-9]', '_' )]) = Grid.LensletGridModel;
end
Out.Listing = LFTestListFiles( P.WhiteProc, true );
end

%---------------------------------------------------------------------------------------------------
function [FileOptions, DecodeOptions] = DecodeSettings( P, Pipe )
% As in the paper's runner; PC decodes with the projective decoder, as in the add-on's examples
FileOptions.OutputPrecision = 'uint8';
FileOptions.SaveWeight = true;
FileOptions.OutputFormat = 'mat';
FileOptions.OutputPath = P.Decoded;
DecodeOptions.WhiteImageDatabasePath = P.WhiteProc;
if( strcmp( Pipe, 'PC' ) )
    DecodeOptions.Fn_Decode = 'LFDecodeLensletImageProj';
end
end

%---------------------------------------------------------------------------------------------------
function Out = DecodeSet( WD, Set, Pipe )
if( strcmp( Pipe, 'PC' ) )
    RequireMethod( WD, 'PC-4D' );
else
    RequireMethod( WD, 'TL' );
end
P = Paths( WD, Set, Pipe );
[FileOptions, DecodeOptions] = DecodeSettings( P, Pipe );
LFUtilDecodeLytroFolder( P.Raw, FileOptions, DecodeOptions );
Out.Listing = LFTestListFiles( P.Decoded, true );
Decoded = dir( fullfile( P.Decoded, '*.mat' ) );
Out.First = load( fullfile( Decoded(1).folder, Decoded(1).name ) );
end

%---------------------------------------------------------------------------------------------------
function Out = Calibrate( WD, Set, Method, Overrides )
RequireMethod( WD, Method );
P = Paths( WD, Set, MethodPipeline( Method ), Method );
CalOptions = LFReadMetadata( fullfile( WD, 'CalOptions.json' ) );
CalOptions = SetupMethod( Method, CalOptions );
F = fieldnames( Overrides );
for( i = 1:length(F) )
    CalOptions.(F{i}) = Overrides.(F{i});
end
FileOptions.WorkingPath = P.Cal;
LFUtilCalLensletCam( P.Decoded, CalOptions, FileOptions );
CalInfo = LFReadMetadata( fullfile( P.Cal, 'CalInfo.json' ) );
Out.KeyNumbers = LFTestCalKeyNumbers( CalInfo );
Out.CalInfo = CalInfo;
Out.Listing = LFTestListFiles( P.Cal, true );
end

%---------------------------------------------------------------------------------------------------
function Out = PoseEval( WD, Set, Method )
RequireMethod( WD, Method );
if( ~exist( 'LFCalEvalPoses', 'file' ) )
    LFTestSkip( 'pose evaluator (LFCalEvalPoses) not on the path' );
end
P = Paths( WD, Set, MethodPipeline( Method ), Method );
if( ~exist( fullfile( P.Cal, 'CalInfo.json' ), 'file' ) )
    error( 'LFTest:Input', 'No calibration from the Calibrate test' );
end
FileOptions.CalInfoFname = fullfile( P.Cal, 'CalInfo.json' );
FileOptions.PosesFname = fullfile( P.Raw, 'CalPoses.json' );
FileOptions.MountingFname = fullfile( P.Raw, 'TargetMounting.json' );
FileOptions.SaveResult = false;
[PoseErr, Mounting] = LFUtilEvalCalPoses( P.Cal, struct( 'ShowDisplay', false ), FileOptions );
Out.PoseErr = PoseErr;
Out.Mounting = Mounting;
% The paper's Table 2 quantities, for a quick look in the results
Out.Table2 = struct( 'RMSE_mm', NaN, ...
    'MeanTransErr_mm', 1e3 * PoseErr.Stats.TransErr_m.Mean, ...
    'MeanRotErr_deg', PoseErr.Stats.RotErr_deg.Mean );
CalInfo = LFReadMetadata( FileOptions.CalInfoFname );
K = LFTestCalKeyNumbers( CalInfo );
if( isfield( K, 'RMSE' ) )
    Out.Table2.RMSE_mm = 1e3 * K.RMSE;
end
fprintf( '%s %s: RMSE %.3f mm, translation %.2f mm, rotation %.2f deg\n', Set, Method, ...
    Out.Table2.RMSE_mm, Out.Table2.MeanTransErr_mm, Out.Table2.MeanRotErr_deg );
end

%---------------------------------------------------------------------------------------------------
function Out = Rectify( WD, Set, Method )
RequireMethod( WD, Method );
P = Paths( WD, Set, MethodPipeline( Method ), Method );
LFUtilProcessCalibrations( P.Cal );
Imgs = [dir( fullfile( P.Raw, '*.LFR' ) ); dir( fullfile( P.Raw, '*.lfr' ) )];
mkdir( P.Rect );
copyfile( fullfile( Imgs(1).folder, Imgs(1).name ), P.Rect );
[FileOptions, DecodeOptions] = DecodeSettings( P, MethodPipeline( Method ) );
FileOptions.OutputPath = P.Rect;
DecodeOptions.OptionalTasks = {'Rectify'};
RectOptions.CalibrationDatabasePath = P.Cal;
if( strcmp( MethodPipeline( Method ), 'PC' ) )
    RectOptions.Fn_DefaultRectCamera = 'PC_DefaultRectCamera';
end
LFUtilDecodeLytroFolder( fullfile( P.Rect, Imgs(1).name ), FileOptions, DecodeOptions, RectOptions );
Decoded = dir( fullfile( P.Rect, '*.mat' ) );
Out = load( fullfile( Decoded(1).folder, Decoded(1).name ) );
if( isfield( Out, 'LF' ) && size( Out.LF, 5 ) > 3 )
    Out.ValidFraction = mean( reshape( Out.LF(:,:,:,:,end) > 0, [], 1 ) );
end
end
