function CalVisOptions = LFVisEvaluatePoses(CalVisOptions)
    CalInfo = LFReadMetadata(CalVisOptions.CalFile);
    CalOptions = CalInfo.CalOptions;
    
    %---Defaults---
    DrawFrameSizeMult = LFDefaultVal( 'DrawFrameSizeMult', 1 );
    BaseColour = LFDefaultVal( 'BaseColour', [1,0,0] );
    
    %---Get Estimated extrinsics from calibration ---
    % Format: n x vector of [X, Y, Z, theta_X, theta_Y, theta_Z] as axis-angle
    H_ct = CalVisOptions.H_ct;
    NcamPoses = size(H_ct,1);
    
    %---read Robot pose file---
    % Effector pose in robot frame
    H_re = CalVisOptions.H_re;   
    NroboPoses = size(H_re,1);
    
    % Import target point set in terget frame
    CalTarget = LFModCalTargetChecker( CalOptions );
    P_t = zeros(length(CalTarget),6);
    P_t(:,1:2) = CalTarget(1:2,:)';

   
    % Import Camera to robot transform from setup estimation
    H_rc = CalVisOptions.H_rc;
    
    % Import Camera to robot transform from setup estimation
    H_et = CalVisOptions.H_et;
    
    % Create comparison point sets and plot in Robot frame
    [P_rc, P_rr] = plot3Dfigure(H_rc, H_et, H_ct, H_re,P_t, CalVisOptions);
    
    % Generate error metrics  
    camTransSE = error3d(P_rc(:,1:3),P_rr(:,1:3));
    fprintf('3d Sum of Squares error: %f0.3 ',camTransSE)
    camRotSE = error3DAngle(P_rc(:,4:6),P_rr(:,4:6));
    fprintf('Mean Rotational error (rad): %f0.3 ',camTransSE)

    % Error relative to depth of point in camera frame 
    % NOTE: Change value depending on table setup (X = M_rc(1) etc)
    depthError = camTransSE./(H_rc(1) - P_rr(:,1)) * 100;
    
    LFFigure;
    plot((H_rc(1) - P_rr(:,1)), depthError,'r.');    
    xlabel('Point depth - m')
    ylabel('Relative error - %')
    grid on
    SaveFname = fullfile(CalVisOptions.outputPath, 'depthError'); 
    print(SaveFname,'-depsc2','-r300'); 
    
    
    CalVisOptions.poseDepthRMSE = sqrt(mean(depthError.^2)) ;
    
end    
%% Functions
%-------------------------------------------------------------------------
    function rtVec = rotTransM2V(rtMat)
        rtVec = [rtMat(1:3,4)',rodrigues(rtMat(1:3,1:3))'];
    end
%-------------------------------------------------------------------------

    function rtMat = rotTransV2M(rtVec)
        % INPUT: length 3 or 6 vector 
        rtMat = eye(4);
        rtMat(1:3,1:3) = rodrigues(rtVec(end-2:end));
        rtMat(1:3,4) = rtVec(1:3);
    end
          
%-------------------------------------------------------------------------
    
    function ptsOut = transformPtSet(ptsIn,rotVec)
        % Function transforms point set by Rotation vector        
        outIdx = 1;
        ptsOut = [];
        for poseIdx = 1:size(rotVec,1)          
            C = rotTransV2M(rotVec(poseIdx,:));
            for pointIdx = 1:size(ptsIn,1)                
                P_T = rotTransV2M(ptsIn(pointIdx,:));
                P_R = C * P_T;
                P_r = rotTransM2V(P_R);               
                ptsOut(outIdx,:) = [P_r,1];
                outIdx = outIdx + 1;
            end
        end
    end
%-------------------------------------------------------------------------

	function [P_rc, P_rr] = plot3Dfigure(M_rc, M_et, C_ct, C_re,P_t, CalVisOptions)
        
        % Setup figure, axis etc.
        LFFigure;

        % Plot Robot Origin
        plot3(0,0,0, 'k+','MarkerSize',20,'Linewidth',2);hold on
        LFplotCameraPose([0,0,0,0,0,0],1,[0.8,0.8,0.8]);
        text(0,0,0, '  Robot Origin,','Color','black','FontSize',12);
        
        % Plot Camera EP
        plot3(M_rc(1),M_rc(2),M_rc(3),'b.','MarkerSize',5);
        text(M_rc(1),M_rc(2),M_rc(3), '  Camera EP est,','Color','blue','FontSize',12);
        LFplotCameraPose(M_rc(1:6),1,[0,0,0.6]);
        
        % Create and plot camera point set
        P_c = transformPtSet(P_t,C_ct);
        P_rc = transformPtSet(P_c, M_rc);
  
        LFplotTargetPoints(P_rc(:,1:3),'r.',10);
        
        % Plot CS frames       
        for pointIDX = 1:length(P_t):length(P_c)
            CS_rc = transformPtSet(P_c(pointIDX,:), M_rc);
            LFplotCameraPose(CS_rc,1,[0.8,0,0]);
        end
        
        % Create robot point set
        P_e = transformPtSet(P_t,M_et);
        P_rr = transformPtSet(P_e,C_re);
        
        % Plot robot points in robot frame
        LFplotTargetPoints(P_rr(:,1:3)',['bo'],3);
        
        xlabel('X');ylabel('Y');zlabel('Z');
        view([45,20])
        axis equal
        grid on
        SaveName = fullfile(CalVisOptions.outputPath,'poseError3D'); 
        print(SaveName,'-depsc2','-r300');
        
	end 
%-------------------------------------------------------------------------
    function LFplotTargetPoints(PtSet,PtMarker,PtSize)
        plot3(PtSet(1,:),PtSet(2,:),PtSet(3,:),PtMarker,'MarkerSize',PtSize);
    end

%-------------------------------------------------------------------------

    function E = error3d(ptSet1, ptSet2)
        % Function calculates the SSE error between 2 x 3D pt sets
        E = (ptSet1(:,1)-ptSet2(:,1)).^2 + (ptSet1(:,2)-ptSet2(:,2)).^2 + (ptSet1(:,3)-ptSet2(:,3)).^2;
    end
%-------------------------------------------------------------------------

    % function d_theta = error3DAngle(rotSet1,rotSet2)
    %     %NOTE: This may require external toolbox dependencies
    %     % Convert vector to quaternion
    %     d_theta = [];
    %     for poseIDX = 1:size(rotSet1,1)
    %         q1 = quaternion(rotSet1(poseIDX,:),'rotvec');
    %         q2 = quaternion(rotSet2(poseIDX,:),'rotvec');
    %         % Calculate inner product <q1,q2>
    %         d_theta(poseIDX) = dist(q1,q2);
    %     end
    %     d_theta = rad2deg(d_theta);
    %     %d_theta = acos(2*(innerP^2 - 1));    
    % end
%-------------------------------------------------------------------------

    function d_theta = error3DAngle(rotSet1,rotSet2)
            %NOTE: This may require external toolbox dependencies
           
            d_theta = [];
            for poseIDX = 1:size(rotSet1,1)
                 % Convert vector to matrix
                RCam = rotTransV2M(rotSet1(poseIDX,:));
                RCam = RCam((1:3),(1:3));
                RRobot = rotTransV2M(rotSet2(poseIDX,:));
                RRobot = RRobot((1:3),(1:3));
                 % Error in radians [0,pi]
                d_theta(poseIDX) = norm(logm(RCam*RRobot'));
            end
            d_theta = rad2deg(d_theta);
        end
            
