function [Poses, ErrorStats] = PCHandEyeCalibrate( CalOptions, FileOptions, DebugDraw )
    global paramsToOpt RobotToTargetVg
    
%     paramsToOpt = 'none';
%     paramsToOpt = 'rot';
%     paramsToOpt = 'none';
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
    % Use target measurements as initial estimate
    
    if CalOptions.ExpectedCheckerSpacing_m == [20,20]*1e-3
        % For 20mm target
        InitRobotToTarget = rotz(((pi)/4) - deg2rad(1.1806));
        InitRobotToTarget(1:3,4) = [-0.12089,-0.046088,0.052]';
    
    elseif CalOptions.ExpectedCheckerSpacing_m == [9.03, 8.95]*1e-3
        % For 9mm target
        InitRobotToTarget = rotz(((pi)/4) - deg2rad(2.0926));
        InitRobotToTarget(1:3,4) = [-0.056308,-0.010883,0.048]';
    
    else
        InitRobotToTarget = rotz(pi/4);
        InitRobotToTarget(1:2,4) = -CalOptions.ExpectedCheckerSpacing_m .* (CalOptions.ExpectedCheckerSize+1)/2;
    
    end
    
    ToolToTargetFrame = rotx(pi);

    InitRobotToTarget = InitRobotToTarget * ToolToTargetFrame;
    InitRobotToTargetV = ToVec(InitRobotToTarget);

    InitRobotToTargetV(4:6) = [2.8679, 1.2551, 0.0002129];
    % Select variables to optimise
    RobotToTargetVg = InitRobotToTargetV;

    if strcmp(paramsToOpt, 'none')
        Params0 = InitCamToRobotV;
    elseif strcmp(paramsToOpt, 'rot')
        Params0 = [InitCamToRobotV, InitRobotToTargetV(4:6)];
    else
        Params0 = [InitCamToRobotV, InitRobotToTargetV];
    end
    
    %------------------------------------------------------------------------
    ObjectiveFunc = @(Params) FindPoseErr( Params, CalPoses, RobotPoses, CalOptions );
    OptimOptions = optimset('Display','iter', ...
	    'TolX', 0, ...
	    'TolFun', 0, ...
	    'MaxFunEvals', inf, ...
	    'MaxIter', 20 );
    
    Params = lsqnonlin(ObjectiveFunc, Params0, [],[], OptimOptions);
    PoseErr = FindPoseErr( Params, CalPoses, RobotPoses, CalOptions, DebugDraw );
%     Terr = PoseErr(:,1:3);
    Terr = PoseErr(:,1);
%     Rerr = PoseErr(:,4:6);
    Rerr = PoseErr(:,2);
    
    % Use Mean; Values are all positive, outliers are not large, small
    % number of samples
    ErrorStats.RMSTransErr = sqrt(mean(Terr(:).^2));
    ErrorStats.RMSRotErr_deg = sqrt(mean(Rerr(:).^2)) * 180/pi;
    ErrorStats.MeanTransError = mean(Terr(:));
    ErrorStats.MeanRotErrorDeg = rad2deg(mean(Rerr(:)));

    CamToRobotV = Params(1:6);
    
    if strcmp(paramsToOpt, 'rot')
        RobotToTargetV(1:3) = RobotToTargetVg(1:3);
        RobotToTargetV(4:6) = Params(7:9);

    elseif strcmp(paramsToOpt, 'none')
        RobotToTargetV = RobotToTargetVg;
    else
        RobotToTargetV = Params(7:12);
    end
    Poses.CamToRobot = CamToRobotV;
    Poses.RobotToTarget = RobotToTargetV;
end
%------------------------------------------------------------------------
function PoseErr = FindPoseErr( Params, CamToTargetPoses, RobotPoses, CalOptions, DebugDraw )
    global paramsToOpt RobotToTargetVg
    PoseErr = [];
    DebugDraw = LFDefaultVal('DebugDraw', false);
    
    if( DebugDraw )
	    InitFigs();
    end
    % Default is optimisation of R-T pose and translation
    CamToRobotV_ = Params(1:6);
    
    % Optimisation of R-T pose only
    if strcmp(paramsToOpt, 'none')
        RobotToTargetV_ = RobotToTargetVg;
    elseif strcmp(paramsToOpt, 'rot')
        RobotToTargetV_(1:3) = RobotToTargetVg(1:3);
        RobotToTargetV_(4:6) = Params(7:9);   
    else
        RobotToTargetV_ = Params(7:12);
    end
   
    CamToRobot = ToMat(CamToRobotV_);
    RobotToTarget = ToMat(RobotToTargetV_);
    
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
        % Use rotation error metric 6 from Huynh, D.Q. Metrics for 3D Rotations: Comparison and Analysis. J Math Imaging Vis 35, 155–164 (2009). https://doi.org/10.1007/s10851-009-0161-2
        RCam = CenterTargetThroughCam((1:3),(1:3));
        RRobot = CenterTargetThroughRobot((1:3),(1:3));
        % Error in radians [0,pi]
        RotErrorRad = norm(logm(RCam*RRobot'));

        DistErrorM = error3d(TargetThroughCamV(1:3),TargetThroughRobotV(1:3));
% 	    CurErr = (TargetThroughCamV - TargetThroughRobotV).^2; lsqnonlin
% 	    expects list of error functions, sum of squares calculated
% 	    internally
        CurErr = [DistErrorM;RotErrorRad];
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

function E = error3d(ptSet1, ptSet2)
        % Function calculates the L2 error between 2 x 3D pt sets
        E = sqrt((ptSet1(1)-ptSet2(1)).^2 + (ptSet1(2)-ptSet2(2)).^2 + (ptSet1(3)-ptSet2(3)).^2);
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
