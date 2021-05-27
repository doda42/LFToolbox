function [Poses, ErrorStats] = PCHandEyeCalibrate( CalOptions, FileOptions, DebugDraw )

DebugDraw = LFDefaultVal('DebugDraw', false);

%---
CalPoses = LFReadMetadata(FileOptions.CalFile);
RobotPoses = LFReadMetadata(FileOptions.PoseFile);

CalPoses = CalPoses.EstCamPosesV';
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
ObjectiveFunc = @(Params) FindPoseErr( Params, CalPoses, RobotPoses );
OptimOptions = optimset('Display','iter', ...
	'TolX', 0, ...
	'TolFun', 0, ...
	'MaxFunEvals', inf, ...
	'MaxIter', 20 );

Params = lsqnonlin(ObjectiveFunc, Params0, [],[], OptimOptions);

PoseErr = FindPoseErr( Params, CalPoses, RobotPoses, DebugDraw );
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
function PoseErr = FindPoseErr( Params, CamToTargetPoses, RobotPoses, DebugDraw )
PoseErr = [];
DebugDraw = LFDefaultVal('DebugDraw', false);

if( DebugDraw )
	InitFigs();
end

CamToRobotV = Params(1:6);
RobotToTargetV = Params(7:12);

CamToRobot = ToMat(CamToRobotV);
RobotToTarget = ToMat(RobotToTargetV);

NPoses = size(CamToTargetPoses,2);

for( iPose=1:NPoses )
	CurRobotPoseV = RobotPoses(:,iPose);
	CurCamToTargetPoseV = CamToTargetPoses(:,iPose);
	
	CurRobotPose = ToMat(CurRobotPoseV);
	CurCamToTargetPose = ToMat(CurCamToTargetPoseV);
	
	TargetThroughRobot = CurRobotPose*RobotToTarget;
	TargetThroughCam = CamToRobot^-1 * CurCamToTargetPose;
	
	if( DebugDraw )
		LFFigure(101);
		ddplotframe(CamToRobot^-1, 0.1);
		ddplotframe(TargetThroughRobot, 0.1);
		ddplotframe(TargetThroughCam, 0.1);
		title('Camera and targets');
		
		LFFigure(102);
		ddplotframe(RobotToTarget, 1e-1);
		title('Robot to target');
		
		LFFigure(103);
		ddplotframe(CamToRobot^-1, 1e-1);
		title('Robot to Camera');
		
		drawnow
	end
	
	TargetThroughCamV = ToVec(TargetThroughCam)';
	TargetThroughRobotV = ToVec(TargetThroughRobot)';
	
	CurErr = (TargetThroughCamV - TargetThroughRobotV).^2;
	PoseErr(iPose,:) = CurErr;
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
