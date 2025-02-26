function [Poses, ErrorStats] = PCHandEyeCalibrateBOK( CalVisOptions,CalInfo, DebugDraw )

DebugDraw = LFDefaultVal('DebugDraw', false);

%---

% CalPoses = LFReadMetadata(FileOptions.CalFile);
RobotPoses = LFReadMetadata(CalVisOptions.poseFile);

CalOptions = CalInfo.CalOptions;
CalPoses = CalInfo.EstCamPosesV';
RobotPoses = RobotPoses.ArmPoses';

InitRobotToCam = eye(4);
InitCamToRobot = InitRobotToCam^-1;
InitCamToRobotV = ToVec(InitCamToRobot);

%---
% todo[refactor] make this a parameter, at least the init rotation, probably the whole init pose
InitRobotToTarget = rotz(pi/4);
InitRobotToTarget(1:2,4) = -CalOptions.ExpectedCheckerSpacing_m .* (CalOptions.ExpectedCheckerSize+1)/2;

ToolToTargetFrame = rotx(pi);
InitRobotToTarget = InitRobotToTarget * ToolToTargetFrame;
InitRobotToTargetV = ToVec(InitRobotToTarget);

Params0 = [InitCamToRobotV, InitRobotToTargetV];

%------------------------------------------------------------------------
ObjectiveFunc = @(Params) FindPoseErr( Params, CalPoses, RobotPoses, CalOptions );
OptimOptions = optimset('Display','iter', ...
	'TolX', 0, ...
	'TolFun', 0, ...
	'MaxFunEvals', inf, ...
	'MaxIter', 20 );

Params = lsqnonlin(ObjectiveFunc, Params0, [],[], OptimOptions);

PoseErr = FindPoseErr( Params, CalPoses, RobotPoses, CalOptions, DebugDraw );
Terr = PoseErr(:,1:3);
Rerr = PoseErr(:,4:6);

ErrorStats.RMSTransErr = sqrt(mean(Terr(:)));
ErrorStats.RMSRotErr_deg = sqrt(mean(Rerr(:))) * 180/pi;

CamToRobotV = Params(1:6);
RobotToTargetV = Params(7:12);

Poses.CamToRobot = CamToRobotV;
Poses.RobotToTarget = RobotToTargetV;

end

%------------------------------------------------------------------------
function PoseErr = FindPoseErr( Params, CamToTargetPoses, RobotPoses, CalOptions, DebugDraw )
PoseErr = [];
DebugDraw = LFDefaultVal('DebugDraw', false);

if( DebugDraw )
	InitFigs();
end

CamToRobotV = Params(1:6);
RobotToTargetV = Params(7:12);

CamToRobot = ToMat(CamToRobotV);
RobotToTarget = ToMat(RobotToTargetV);

BoardExtents = CalOptions.ExpectedCheckerSize .* CalOptions.ExpectedCheckerSpacing_m;
CornerToCenter = eye(4);
CornerToCenter(1:2,4) = BoardExtents ./ 2;
PlotScale = mean(BoardExtents);

NPoses = size(CamToTargetPoses,2);

for( iPose=1:NPoses )
	CurRobotPoseV = RobotPoses(:,iPose);
	CurCamToTargetPoseV = CamToTargetPoses(:,iPose);
	
	CurRobotPose = ToMat(CurRobotPoseV);
	CurCamToTargetPose = ToMat(CurCamToTargetPoseV);
	
	TargetThroughRobot = CurRobotPose*RobotToTarget;
	TargetThroughCam = CamToRobot^-1 * CurCamToTargetPose;
	
	CenterTargetThroughRobot = TargetThroughRobot * CornerToCenter;
	CenterTargetThroughCam = TargetThroughCam * CornerToCenter;
	
	if( DebugDraw )
		LFFigure(101);
		ddplotframe(CamToRobot^-1, 0.1);
% 		ddplotframe(CenterTargetThroughRobot, PlotScale);
% 		ddplotframe(CenterTargetThroughCam, PlotScale);
		ddPlotTarget(TargetThroughRobot, CalOptions, 'b');
		ddPlotTarget(TargetThroughCam, CalOptions, 'r');

		title('Camera and targets');
	end
	
	TargetThroughCamV = ToVec(CenterTargetThroughCam)';
	TargetThroughRobotV = ToVec(CenterTargetThroughRobot)';

	CurErr = (TargetThroughCamV - TargetThroughRobotV).^2;
	PoseErr(iPose,:) = CurErr;
end

if( DebugDraw )
	LFFigure(102);
	ddplotframe(RobotToTarget, 1e-1);
	title('Robot to target');
	
	LFFigure(103);
	ddplotframe(CamToRobot^-1, 1e-1);
	title('Robot to Camera');
	
	LFFigure(104);
	cla
	ddplotframe(CamToRobot^-1, 1e-1);
	view(3)
	hold on
	axis equal
	grid on
	xlabel('x'); ylabel('y'); zlabel('z');
	title('Camera');
	
	drawnow
end

end

%------------------------------------------------------------------------
function R = ToMat( Vec )
R = rodrigues( Vec(4:6) );
R(1:3,4) = Vec(1:3);
R(4,4)=1;
end

%------------------------------------------------------------------------
function Vec = ToVec( R )
Vec(1:3) = R(1:3,4);
Vec(4:6) = rodrigues( R(1:3,1:3) );
end

%------------------------------------------------------------------------f
function InitFigs
for( iFig = 1:3 )
	LFFigure( 100+iFig );
	cla
	grid on
	ddplotframe(eye(4), 0.1);
	view(3)
	hold on
	axis equal
	xlabel('x'); ylabel('y'); zlabel('z');
end
end
