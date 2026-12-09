% LFCalEvalPoses - evaluate calibration-estimated target poses against robot arm poses
%
% Usage:
%
%     [PoseErr, Mounting] = LFCalEvalPoses( TargetInCamV, EndEffectorInBaseV, CalOptions, [EvalOptions] )
%
% Checks the target poses estimated by a camera calibration against an independent reference: a
% robot arm holding the calibration target in front of a fixed camera. The arm reports the pose of
% its end effector; the calibration reports the pose of the target relative to the camera. Two
% fixed transforms are unknown, the camera's pose relative to the robot base and the target's pose
% relative to the end effector, and for every image the chain through the robot and the chain
% through the camera must place the target at the same position in space:
%
%     EndEffectorInBase{i} * TargetInEndEffector = CamInBase * TargetInCam{i}
%
% The two unknown transforms are found in closed form (rotations from the axes of relative motions
% between pairs of poses, then translations by linear least squares), so no hand measurement or
% initial guess is needed, then refined by nonlinear least squares minimising the distance between
% corresponding checkerboard corners placed by each chain. The disagreement that remains for each
% image measures the error in that image's estimated pose, along with error in the robot poses.
%
% Because the two transforms are fitted to the same poses they are evaluated on, the fitted errors
% are optimistic: the fit absorbs some of the pose error. The leave-one-out errors avoid this by
% evaluating each pose using transforms fitted to all other poses. They are the fairer measure for
% comparing calibration methods, especially with few poses.
%
% Inputs:
%
%     TargetInCamV : Nx6 target poses from calibration, one row per image, [x,y,z, rx,ry,rz]:
%                    translation and Rodrigues rotation vector, as in EstCamPosesV in CalInfo.json.
%                    Applied as a homogeneous transform, each maps target coordinates to camera
%                    coordinates.
%
%     EndEffectorInBaseV : Nx6 robot end effector poses, same format and units, mapping end
%                    effector coordinates to robot base coordinates, in the same image order.
%                    Universal Robots arms report poses in this form.
%
%     CalOptions : The calibration's options, as saved in CalInfo.json; used for the target geometry
%          .ExpectedCheckerSize : Number of checkerboard corners [x,y]
%     .ExpectedCheckerSpacing_m : Spacing between corners [x,y], in metres
%
%     EvalOptions : struct controlling the evaluation, all fields optional
%                 .LeaveOneOut : Default true; also compute leave-one-out errors, which needs at
%                                least 4 poses and fits the transforms once per pose
%  .MeasuredTargetInEndEffectorV : Optional hand-measured target mounting, [x,y,z, rx,ry,rz]; not
%                                used in the fit, but compared with the fitted mounting to catch
%                                frame and ordering errors
%                     .OptTolFun : Default 1e-12; lsqnonlin tolerance on the residual
%                       .Display : Default 'off'; lsqnonlin display level
%
% Outputs:
%
%     PoseErr : struct of errors
%           .TransErr_m : per-pose distance between the target centre placed by each chain, metres
%         .RotErr_deg : per-pose angle of the rotation between the target orientations placed by
%                       each chain (geodesic distance), degrees
%       .CornerRMS_m : per-pose RMS distance over all checkerboard corners, metres
%            .Stats : Mean, RMS, Median and Max of each of the above
%       .LeaveOneOut : the same fields, computed leave-one-out, when enabled
%
%     Mounting : the fitted transforms
%                .CamInBaseV : camera pose in the robot base frame, [x,y,z, rx,ry,rz]
%      .TargetInEndEffectorV : target pose in the end effector frame, [x,y,z, rx,ry,rz]
%       .MeasuredDiffTrans_m : if a measured mounting was given, its distance from the fitted one
%     .MeasuredDiffRot_deg : and the angle between them
%
% The target centre is the centre of the checkerboard corner grid. Translation errors depend on
% this choice of reference point; rotation errors do not.
%
% See also: LFUtilEvalCalPoses, LFUtilCalLensletCam, LFCalTargetChecker

% Copyright (c) 2026 Donald G. Dansereau

function [PoseErr, Mounting] = LFCalEvalPoses( TargetInCamV, EndEffectorInBaseV, CalOptions, EvalOptions )

%---Defaults---
EvalOptions = LFDefaultField( 'EvalOptions', 'LeaveOneOut', true );
EvalOptions = LFDefaultField( 'EvalOptions', 'MeasuredTargetInEndEffectorV', [] );
EvalOptions = LFDefaultField( 'EvalOptions', 'OptTolFun', 1e-12 );
EvalOptions = LFDefaultField( 'EvalOptions', 'Display', 'off' );

%---Check inputs---
NPoses = size( TargetInCamV, 1 );
if( size( EndEffectorInBaseV, 1 ) ~= NPoses || size( TargetInCamV, 2 ) ~= 6 || size( EndEffectorInBaseV, 2 ) ~= 6 )
    error( 'LFCalEvalPoses:Input', 'Expected two Nx6 pose lists of the same length; got %dx%d and %dx%d', ...
        size( TargetInCamV ), size( EndEffectorInBaseV ) );
end
if( NPoses < 3 )
    error( 'LFCalEvalPoses:Input', 'At least 3 poses are needed; got %d', NPoses );
end

%---Target geometry: corners, and the centre of the corner grid---
TargetPts = LFCalTargetChecker( CalOptions );
TargetPts = [TargetPts(1:3,:); ones( 1, size( TargetPts, 2 ) )];
TargetCentre = [(CalOptions.ExpectedCheckerSize(:)' - 1) .* CalOptions.ExpectedCheckerSpacing_m(:)' / 2, 0, 1]';

%---Convert to homogeneous transforms---
C = cell( 1, NPoses );
B = cell( 1, NPoses );
for( i = 1:NPoses )
    C{i} = VecToMat( TargetInCamV(i,:) );
    B{i} = VecToMat( EndEffectorInBaseV(i,:) );
end

%---Fit to all poses, evaluate---
[X, Y] = FitMounting( B, C, TargetPts, EvalOptions );
PoseErr = FindErrors( B, C, X, Y, TargetPts, TargetCentre, 1:NPoses );
Mounting.CamInBaseV = MatToVec( X );
Mounting.TargetInEndEffectorV = MatToVec( Y );

%---Compare with a measured mounting, if given---
if( ~isempty( EvalOptions.MeasuredTargetInEndEffectorV ) )
    Ymeas = VecToMat( EvalOptions.MeasuredTargetInEndEffectorV );
    Mounting.MeasuredDiffTrans_m = norm( Ymeas(1:3,4) - Y(1:3,4) );
    Mounting.MeasuredDiffRot_deg = RotAngle_deg( Ymeas(1:3,1:3), Y(1:3,1:3) );
end

%---Leave-one-out: evaluate each pose with transforms fitted to all the others---
if( EvalOptions.LeaveOneOut )
    if( NPoses < 4 )
        error( 'LFCalEvalPoses:Input', 'Leave-one-out evaluation needs at least 4 poses; got %d', NPoses );
    end
    LOO = struct( 'TransErr_m', zeros( NPoses, 1 ), 'RotErr_deg', zeros( NPoses, 1 ), 'CornerRMS_m', zeros( NPoses, 1 ) );
    for( k = 1:NPoses )
        Others = setdiff( 1:NPoses, k );
        [Xk, Yk] = FitMounting( B(Others), C(Others), TargetPts, EvalOptions );
        Err = FindErrors( B, C, Xk, Yk, TargetPts, TargetCentre, k );
        LOO.TransErr_m(k) = Err.TransErr_m;
        LOO.RotErr_deg(k) = Err.RotErr_deg;
        LOO.CornerRMS_m(k) = Err.CornerRMS_m;
    end
    LOO.Stats = FindStats( LOO );
    PoseErr.LeaveOneOut = LOO;
end

end

%---------------------------------------------------------------------------------------------------
function [X, Y] = FitMounting( B, C, TargetPts, EvalOptions )
% Solve B{i} * Y = X * C{i} for X (camera in base) and Y (target in end effector)

[X, Y] = ClosedForm( B, C );

%---Refine: minimise distances between corners placed through the robot and through the camera---
Params0 = [MatToVec( X ), MatToVec( Y )];
OptimOptions = optimoptions( 'lsqnonlin', 'Display', EvalOptions.Display, ...
    'FunctionTolerance', EvalOptions.OptTolFun, 'StepTolerance', 1e-14 );
Params = lsqnonlin( @(P) CornerResiduals( P, B, C, TargetPts ), Params0, [], [], OptimOptions );
X = VecToMat( Params(1:6) );
Y = VecToMat( Params(7:12) );
end

%---------------------------------------------------------------------------------------------------
function [X, Y] = ClosedForm( B, C )
% For each pair of poses i,j: (B{j}*inv(B{i})) * X = X * (C{j}*inv(C{i})), of the form A*X = X*D.
% The rotation axes satisfy axis(A) = Rx * axis(D), solved for Rx by orthogonal Procrustes; then
% (Ra - I) * tx = Rx * td - ta is linear in tx. Y follows from each pose, and is averaged.

NPoses = length( B );
Alpha = [];
Beta = [];
M = [];
V = [];
for( i = 1:NPoses )
    for( j = i+1:NPoses )
        A = B{j} / B{i};
        D = C{j} / C{i};
        Alpha(:,end+1) = rodrigues( A(1:3,1:3) );
        Beta(:,end+1) = rodrigues( D(1:3,1:3) );
        M = [M; A(1:3,1:3) - eye(3)];
        V = [V; D(1:3,4), A(1:3,4)];  % stored for the translation step, once Rx is known
    end
end
if( rank( Alpha, 1e-3 ) < 2 )
    error( 'LFCalEvalPoses:Degenerate', ...
        'The poses rotate about too few distinct axes to determine the mounting; at least two non-parallel rotation axes are needed' );
end

%---Rotation: Rx minimising sum || Alpha - Rx * Beta ||^2---
[U, ~, W] = svd( Beta * Alpha' );
Rx = W * diag( [1, 1, det( W * U' )] ) * U';

%---Translation---
NPairs = size( Alpha, 2 );
Rhs = zeros( 3 * NPairs, 1 );
for( p = 1:NPairs )
    Rows = (p-1)*3 + (1:3);
    Rhs(Rows) = Rx * V(Rows,1) - V(Rows,2);
end
tx = M \ Rhs;
X = [Rx, tx; 0 0 0 1];

%---Y from each pose: Y = inv(B{i}) * X * C{i}; average---
RSum = zeros( 3 );
tSum = zeros( 3, 1 );
for( i = 1:NPoses )
    Yi = B{i} \ (X * C{i});
    RSum = RSum + Yi(1:3,1:3);
    tSum = tSum + Yi(1:3,4);
end
[U, ~, W] = svd( RSum );
Ry = U * diag( [1, 1, det( U * W' )] ) * W';
Y = [Ry, tSum / NPoses; 0 0 0 1];
end

%---------------------------------------------------------------------------------------------------
function Res = CornerResiduals( Params, B, C, TargetPts )
X = VecToMat( Params(1:6) );
Y = VecToMat( Params(7:12) );
NPts = size( TargetPts, 2 );
Res = zeros( 3, NPts, length( B ) );
for( i = 1:length( B ) )
    D = B{i} * Y * TargetPts - X * C{i} * TargetPts;
    Res(:,:,i) = D(1:3,:);
end
Res = Res(:);
end

%---------------------------------------------------------------------------------------------------
function Err = FindErrors( B, C, X, Y, TargetPts, TargetCentre, Idx )
Err.TransErr_m = zeros( length( Idx ), 1 );
Err.RotErr_deg = zeros( length( Idx ), 1 );
Err.CornerRMS_m = zeros( length( Idx ), 1 );
for( n = 1:length( Idx ) )
    i = Idx(n);
    ViaRobot = B{i} * Y;
    ViaCam = X * C{i};
    D = ViaRobot * TargetCentre - ViaCam * TargetCentre;
    Err.TransErr_m(n) = norm( D(1:3) );
    Err.RotErr_deg(n) = RotAngle_deg( ViaRobot(1:3,1:3), ViaCam(1:3,1:3) );
    D = ViaRobot * TargetPts - ViaCam * TargetPts;
    Err.CornerRMS_m(n) = sqrt( mean( sum( D(1:3,:).^2, 1 ) ) );
end
if( length( Idx ) > 1 )
    Err.Stats = FindStats( Err );
end
end

%---------------------------------------------------------------------------------------------------
function Stats = FindStats( Err )
for( Field = {'TransErr_m', 'RotErr_deg', 'CornerRMS_m'} )
    E = Err.(Field{1});
    Stats.(Field{1}) = struct( 'Mean', mean( E ), 'RMS', sqrt( mean( E.^2 ) ), 'Median', median( E ), 'Max', max( E ) );
end
end

%---------------------------------------------------------------------------------------------------
function Angle = RotAngle_deg( R1, R2 )
% Geodesic distance between rotations: the angle of the rotation taking one to the other
R = R1' * R2;
SinTheta = norm( [R(3,2) - R(2,3); R(1,3) - R(3,1); R(2,1) - R(1,2)] ) / 2;
CosTheta = (trace( R ) - 1) / 2;
Angle = atan2( SinTheta, CosTheta ) * 180 / pi;
end

%---------------------------------------------------------------------------------------------------
function T = VecToMat( V )
T = eye( 4 );
T(1:3,1:3) = rodrigues( V(4:6) );
T(1:3,4) = V(1:3);
end

%---------------------------------------------------------------------------------------------------
function V = MatToVec( T )
V = [T(1:3,4)', reshape( rodrigues( T(1:3,1:3) ), 1, 3 )];
end
