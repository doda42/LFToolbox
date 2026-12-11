% LFUtilEvalCalPoses - evaluate a calibration's estimated target poses against robot arm poses
%
% Usage:
%
%     PoseErr = LFUtilEvalCalPoses
%     [PoseErr, Mounting] = LFUtilEvalCalPoses( [InputPath], [EvalOptions], [FileOptions] )
%
% All parameters are optional and take on default values as set in the "Defaults" section at the top
% of the implementation. Pass an empty array "[]" to omit a parameter.
%
% Reprojection error shows how well a camera model fits its own calibration images, but says little
% about whether the model is right: a model with more freedom can fit better and still be wrong.
% Comparing the target poses estimated during calibration against an independent reference is a
% more telling test. This function does that for calibration images taken with the target held by a
% robot arm in front of a fixed camera, as in the palmer2026principals dataset. It reads a
% calibration, the arm pose for each image, and optionally a hand-measured target mounting, then
% calls LFCalEvalPoses to fit the unknown camera and target mountings and report per-image
% translation and rotation errors, both fitted and leave-one-out. Use it to compare calibration
% models on the same images: see LFCalEvalPoses for what the numbers mean.
%
% The arm poses are listed in ascending image-name order of the raw images in the folder holding
% the poses file. Calibration poses are matched to them by image name, so images the calibration
% skipped are handled.
%
% Inputs -- all are optional:
%
%     InputPath : Default '.'; folder holding the calibration (CalInfo.json), and by default the
%                 poses file and the raw images
%
%     EvalOptions : struct controlling the evaluation; also passed to LFCalEvalPoses, see there
%              .ShowDisplay : Default true; plot per-image errors and the target as placed through
%                             the robot and through the camera
%
%     FileOptions : struct controlling file names, relative to InputPath unless absolute
%             .CalInfoFname : Default 'CalInfo.json'
%               .PosesFname : Default 'CalPoses.json'; JSON with ArmPoses, Nx6 [x,y,z, rx,ry,rz]
%                             end effector poses in the robot base frame, metres and radians
%            .MountingFname : Default 'TargetMounting.json'; optional, JSON with EndEffectorToTarget,
%                             a measured target mounting, compared against the fitted one
%               .SaveResult : Default true; save the results next to the calibration
%               .OutputFname : Default 'PoseEval.json'
%
% Outputs:
%
%     PoseErr, Mounting : as returned by LFCalEvalPoses, plus PoseErr.ImageNames
%
% Example, after calibrating the F01-6.5mm set of the palmer2026principals dataset into
% Processed/Cal_TL/F01-6.5mm, run from the dataset's top level; LFDemoCalibration does this:
%
%     LFUtilEvalCalPoses( 'Processed/Cal_TL/F01-6.5mm', [], ...
%         struct( 'PosesFname', fullfile( pwd, 'RAW/F01-6.5mm/CalPoses.json' ) ) );
%
% See also: LFCalEvalPoses, LFUtilCalLensletCam, LFDemoCalibration

% Copyright (c) 2026 Donald G. Dansereau

function [PoseErr, Mounting] = LFUtilEvalCalPoses( InputPath, EvalOptions, FileOptions )

%---Defaults---
InputPath = LFDefaultVal( 'InputPath', '.' );
EvalOptions = LFDefaultField( 'EvalOptions', 'ShowDisplay', true );
FileOptions = LFDefaultField( 'FileOptions', 'CalInfoFname', 'CalInfo.json' );
FileOptions = LFDefaultField( 'FileOptions', 'PosesFname', 'CalPoses.json' );
FileOptions = LFDefaultField( 'FileOptions', 'MountingFname', 'TargetMounting.json' );
FileOptions = LFDefaultField( 'FileOptions', 'SaveResult', true );
FileOptions = LFDefaultField( 'FileOptions', 'OutputFname', 'PoseEval.json' );

%---Read the calibration and the arm poses---
CalInfoFname = InPath( InputPath, FileOptions.CalInfoFname );
PosesFname = InPath( InputPath, FileOptions.PosesFname );
CalInfo = LFReadMetadata( CalInfoFname );
Poses = LFReadMetadata( PosesFname );
TargetInCamV = CalInfo.EstCamPosesV;
ArmPoses = Poses.ArmPoses;

%---Match calibration poses to arm poses by image name---
CalImages = cellstr( CalInfo.CalOptions.FileList );
CalImages = regexprep( CalImages, '^.*[\\/]', '' );  % drop folders
CalImages = regexprep( CalImages, '__.*$', '' );     % drop suffixes such as __CheckerCorners.mat
RawFolder = fileparts( PosesFname );
RawImages = [dir( fullfile( RawFolder, '*.lfr' ) ); dir( fullfile( RawFolder, '*.LFR' ) ); ...
    dir( fullfile( RawFolder, '*.raw' ) ); dir( fullfile( RawFolder, '*.RAW' ) )];
RawImages = unique( regexprep( {RawImages.name}, '\.[^.]*$', '' ) );  % sorted base names
if( length( RawImages ) == size( ArmPoses, 1 ) )
    [Found, ArmIdx] = ismember( CalImages, RawImages );
    if( ~all( Found ) )
        error( 'LFUtilEvalCalPoses:Match', 'Calibration images not found among the raw images in %s: %s', ...
            RawFolder, strjoin( CalImages(~Found), ', ' ) );
    end
elseif( length( CalImages ) == size( ArmPoses, 1 ) )
    warning( 'LFUtilEvalCalPoses:Match', ...
        'Raw images not found next to %s; assuming calibration images and arm poses are in the same order', PosesFname );
    ArmIdx = 1:length( CalImages );
else
    error( 'LFUtilEvalCalPoses:Match', ...
        '%d arm poses, %d calibrated images and %d raw images: can''t tell which pose belongs to which image', ...
        size( ArmPoses, 1 ), length( CalImages ), length( RawImages ) );
end
EndEffectorInBaseV = ArmPoses(ArmIdx,:);

%---Optional measured mounting---
MountingFname = InPath( InputPath, FileOptions.MountingFname );
if( ~isfield( EvalOptions, 'MeasuredTargetInEndEffectorV' ) && exist( MountingFname, 'file' ) )
    MountingFile = LFReadMetadata( MountingFname );
    EvalOptions.MeasuredTargetInEndEffectorV = MountingFile.EndEffectorToTarget(:)';
end

%---Evaluate---
fprintf( 'Evaluating %d calibration poses against arm poses...\n', length( CalImages ) );
[PoseErr, Mounting] = LFCalEvalPoses( TargetInCamV, EndEffectorInBaseV, CalInfo.CalOptions, ...
    rmfield( EvalOptions, 'ShowDisplay' ) );
PoseErr.ImageNames = CalImages(:);

S = PoseErr.Stats;
fprintf( '  Fitted:        translation mean %.2f mm (RMS %.2f), rotation mean %.3f deg (RMS %.3f)\n', ...
    1e3 * S.TransErr_m.Mean, 1e3 * S.TransErr_m.RMS, S.RotErr_deg.Mean, S.RotErr_deg.RMS );
if( isfield( PoseErr, 'LeaveOneOut' ) )
    S = PoseErr.LeaveOneOut.Stats;
    fprintf( '  Leave-one-out: translation mean %.2f mm (RMS %.2f), rotation mean %.3f deg (RMS %.3f)\n', ...
        1e3 * S.TransErr_m.Mean, 1e3 * S.TransErr_m.RMS, S.RotErr_deg.Mean, S.RotErr_deg.RMS );
end
if( isfield( Mounting, 'MeasuredDiffTrans_m' ) )
    fprintf( '  Fitted target mounting differs from measured by %.1f mm, %.2f deg\n', ...
        1e3 * Mounting.MeasuredDiffTrans_m, Mounting.MeasuredDiffRot_deg );
end

%---Save---
if( FileOptions.SaveResult )
    OutFname = InPath( InputPath, FileOptions.OutputFname );
    GeneratedByInfo = struct( 'mfilename', mfilename, 'time', datestr( now, 'ddmmmyyyy_HHMMSS' ), ...
        'VersionStr', LFToolboxVersion );
    fprintf( 'Saving to %s\n', OutFname );
    LFWriteMetadata( OutFname, LFVar2Struct( GeneratedByInfo, PoseErr, Mounting, EvalOptions, FileOptions ) );
end

%---Display---
if( EvalOptions.ShowDisplay )
    DispResults( PoseErr, Mounting, TargetInCamV, EndEffectorInBaseV, CalInfo.CalOptions );
end

end

%---------------------------------------------------------------------------------------------------
function Fname = InPath( InputPath, Fname )
if( ~isempty( Fname ) && ~( Fname(1) == '/' || Fname(1) == '\' || ~isempty( regexp( Fname, '^[A-Za-z]:', 'once' ) ) ) )
    Fname = fullfile( InputPath, Fname );
end
end

%---------------------------------------------------------------------------------------------------
function DispResults( PoseErr, Mounting, TargetInCamV, EndEffectorInBaseV, CalOptions )
h = findobj( 'Type', 'figure', 'Name', 'Pose evaluation' );
if( isempty( h ) )
    h = figure( 'Name', 'Pose evaluation' );
end
LFFigure( h(1) );
clf

subplot( 1, 2, 1 );
Trans = 1e3 * PoseErr.TransErr_m;
Rot = PoseErr.RotErr_deg;
Legend = {'fitted'};
if( isfield( PoseErr, 'LeaveOneOut' ) )
    Trans = [Trans, 1e3 * PoseErr.LeaveOneOut.TransErr_m];
    Rot = [Rot, PoseErr.LeaveOneOut.RotErr_deg];
    Legend{end+1} = 'leave-one-out';
end
yyaxis left
bar( (1:size( Trans, 1 ))' - 0.2, Trans, 0.35 );
ylabel( 'translation error (mm)' );
yyaxis right
plot( 1:size( Rot, 1 ), Rot, 'o' );
ylabel( 'rotation error (deg)' );
set( gca, 'XTick', 1:length( PoseErr.ImageNames ), 'XTickLabel', PoseErr.ImageNames, 'XTickLabelRotation', 90, ...
    'TickLabelInterpreter', 'none' );
legend( [strcat( Legend, ' trans.' ), strcat( Legend, ' rot.' )], 'Location', 'best' );
title( 'Per-image pose error' );
grid on

subplot( 1, 2, 2 );
X = VecToMat( Mounting.CamInBaseV );
Y = VecToMat( Mounting.TargetInEndEffectorV );
Extent = (CalOptions.ExpectedCheckerSize(:)' - 1) .* CalOptions.ExpectedCheckerSpacing_m(:)';
Outline = [0 0 0 1; Extent(1) 0 0 1; Extent(1) Extent(2) 0 1; 0 Extent(2) 0 1; 0 0 0 1]';
hold on
for( i = 1:size( TargetInCamV, 1 ) )
    ViaRobot = VecToMat( EndEffectorInBaseV(i,:) ) * Y * Outline;
    ViaCam = X * VecToMat( TargetInCamV(i,:) ) * Outline;
    plot3( ViaRobot(1,:), ViaRobot(2,:), ViaRobot(3,:), 'b' );
    plot3( ViaCam(1,:), ViaCam(2,:), ViaCam(3,:), 'r' );
end
Axes = X * [0 0 0 1; 0.05 0 0 1; 0 0 0 1; 0 0.05 0 1; 0 0 0 1; 0 0 0.05 1]';
plot3( Axes(1,:), Axes(2,:), Axes(3,:), 'k', 'LineWidth', 2 );
axis equal
grid on
view( 3 );
xlabel( 'x (m)' ); ylabel( 'y (m)' ); zlabel( 'z (m)' );
title( 'Targets via robot (blue) and camera (red); camera axes (black)' );
end

%---------------------------------------------------------------------------------------------------
function T = VecToMat( V )
T = eye( 4 );
T(1:3,1:3) = rodrigues( V(4:6) );
T(1:3,4) = V(1:3);
end
