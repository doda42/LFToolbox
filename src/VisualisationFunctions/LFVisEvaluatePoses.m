function CalVisOptions = LFVisEvaluatePoses(CalVisOptions, CamPoseEst)
    
    
    %---Defaults---
    DrawFrameSizeMult = LFDefaultVal( 'DrawFrameSizeMult', 1 );
    BaseColour = LFDefaultVal( 'BaseColour', [1,0,0] );
    
    %---Get Estimated extrinsics from calibration ---
    % Format: n x vector of [X, Y, Z, theta_X, theta_Y, theta_Z] as axis-angle
    C_ct = CamPoseEst;
    NcamPoses = size(C_ct,1);
    
    %---read Robot pose file---
    % Effector pose in robot frame
    C_re = CalVisOptions.C_re;   
    NroboPoses = size(C_re,1);
    
    % Import target point set in terget frame
    P_t = CalVisOptions.P_t;
   
    % Import Camera to robot transform from setup estimation
    M_rc = CalVisOptions.M_rc;
    
    % Import Camera to robot transform from setup estimation
    M_et = CalVisOptions.M_et;
    
    % Create comparison point sets and plot in Robot frame
    [P_rc, P_rr] = plot3Dfigure(M_rc, M_et, C_ct, C_re,P_t, CalVisOptions);
    
    % Generate error metrics  
    camTransSE = error3d(P_rc(:,1:3),P_rr(:,1:3));
    
    camRotSE = error3DAngle(P_rc(:,4:6),P_rr(:,4:6));
    % Error relative to depth of point in camera frame 
    % NOTE: Change value depending on table setup (X = M_rc(1) etc)
    depthError = camTransSE./(M_rc(1) - P_rr(:,1)) * 100;
    
    LFFigure;
    plot((M_rc(1) - P_rr(:,1)), depthError,'r.');    
    xlabel('Point depth - m')
    ylabel('Relative error - %')
    grid on
    SaveFname = fullfile(CalVisOptions.outputPath, 'depthError'); 
    print(SaveFname,'-depsc2','-r300'); 
    
    % Save outputs to Structure
    CalVisOptions.poseTransRMSE = sqrt(mean(camTransSE));    
    CalVisOptions.poseRotRMSE = sqrt(mean(camRotSE.^2));
    CalVisOptions.poseDepthRMSE = sqrt(mean(depthError.^2)) ;
    CalVisOptions
    
    
%% Functions

    function rtVec = rotTransM2V(rtMat)
        rtVec = [rtMat(1:3,4)',rodrigues(rtMat(1:3,1:3))'];
    end

    function rtMat = rotTransV2M(rtVec)
        % INPUT: length 3 or 6 vector 
        rtMat = eye(4);
        rtMat(1:3,1:3) = rodrigues(rtVec(end-2:end));
        rtMat(1:3,4) = rtVec(1:3);
    end
          
    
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
  
        LFplotTargetPoints(P_rc(:,1:3)',['r.'],10);
        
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

    function LFplotTargetPoints(PtSet,PtMarker,PtSize)
        plot3(PtSet(1,:),PtSet(2,:),PtSet(3,:),PtMarker,'MarkerSize',PtSize);
    end


    function E = error3d(ptSet1, ptSet2)
        % Function calculates the SSE error between 2 x 3D pt sets
        E = (ptSet1(:,1)-ptSet2(:,1)).^2 + (ptSet1(:,2)-ptSet2(:,2)).^2 + (ptSet1(:,3)-ptSet2(:,3)).^2;
    end

    function d_theta = error3DAngle(rotSet1,rotSet2)
        %NOTE: This may require external toolbox dependencies
        % Convert vector to quaternion
        d_theta = [];
        for poseIDX = 1:size(rotSet1,1)
            q1 = quaternion(rotSet1(poseIDX,:),'rotvec');
            q2 = quaternion(rotSet2(poseIDX,:),'rotvec');
            % Calculate inner product <q1,q2>
            d_theta(poseIDX) = dist(q1,q2);
        end
        d_theta = rad2deg(d_theta);
        %d_theta = acos(2*(innerP^2 - 1));    
    end
    function d_theta = error3DAngle2(rotSet1,rotSet2)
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
            
end
