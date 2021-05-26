function CalVisOptions = LFestCalibrationSetup(CalVisOptions, CalInfo)

    %---Defaults---
    DrawFrameSizeMult = LFDefaultVal( 'DrawFrameSizeMult', 1 );
    BaseColour = LFDefaultVal( 'BaseColour', [1,0,0] );
    poseFile = CalVisOptions.poseFile;  
    
    %---Get Estimated poses from calibration ---
    CalOptions = CalInfo.CalOptions;
    C_ct = CalInfo.EstCamPosesV;
    NcamPoses = size(C_ct,1);
    
    %---read Robot pose file---
    % Effector pose in robot frame
    poseData = LFReadMetadata(poseFile);
    C_re = poseData.ArmPoses;
    NroboPoses = size(C_re,1);
    
    % Create target point set in target frame
    CalTarget = LFModCalTargetChecker( CalOptions );
    P_t = zeros(length(CalTarget),6);
    P_t(:,1:2) = CalTarget(1:2,:)';
   
    
    %% Calculate camera pts in robot frame
    % Initialise transform vector between robot and camera CS - M_rc
    % Initialise transform vector between end effector and target CS - M_et
    % Format: [X, Y, Z, theta_X, theta_Y, theta_Z] 
    switch CalVisOptions.tableNumber
        case 'table1' % 30_Hyp1  
            M_rc = [0,-0.925,0.310,-pi/2,0,0];
            M_et = [-0.05115, 0.1125,0.006,-pi,0,0];
        case 'table2' % 30_Hyp2% 30_21_2000,
            M_rc = [0,-1.075,0.310,-pi/2,0,0];
            M_et = [-0.05115, 0.1125,0.006,-pi,0,0];
        case 'table3'  % 55_hyp, 55_40_200 
            M_rc = [0.450,-1.075,0.475,-pi/2,0,0];
            M_et = [-0.05115, 0.1125,0.006,-pi,0,0];
        case 'table4' % 150_84_100
            M_rc = [0.450,-1.550,0.585,-pi/2,0,0];
            M_et = [-0.05115, 0.1125,0.006,-pi,0,0];
        case 'tripod' % 150_200_600
            M_rc = [0.420,-2.985,0.5300,-pi/2,0,0];
            M_et = [-0.05115, 0.1125,0.006,-pi,0,0];
        case 'new' % May 2021
%             M_rc = [0.950,0.350,0.300,-1.2092,-1.2092,1.2092];
%             M_et = [-0.120, 0.060,0.050,0,0,pi/4];
            M_rc = [0.950,0.350,0.300,-1.2092,-1.2092,1.2092];
            M_et = [0, 0.00,0.000,0,0,0];
    end
    

%% Non linear optimisation
     % set initial estimates
    m0 = [M_rc,M_et];
    options = optimoptions('lsqnonlin','Display','final','PlotFcn','optimplotresnorm');
    options.MaxFunctionEvaluations = 1000;

    % Function to start optimiser
    [optM,optValue] = optimiseRotTrans3D(m0,C_ct,C_re,P_t,options);
    
    % Save outputs for visualisation
    TableSetup.M_rc = optM(1:6);
    TableSetup.M_et = optM(7:12);
    TableSetup.C_ct = C_ct;
    TableSetup.C_re = C_re;
    TableSetup.P_t = P_t;
    TableSetup.tableSSE = optValue;
    
    % Set flag for non redo
    CalVisOptions.TableSetupEstimate = true;
    
    fprintf('\n    Table fit SSE: %g m^2\n', optValue);
	
    % Save to posefile.json
    SaveFname = CalVisOptions.tableFile;
    fprintf('\nSaving to %s\n', SaveFname);
    LFWriteMetadata(SaveFname,TableSetup);

%% Functions

    function ptSet = createPtSet(targetPts,Poses)
        
        outIdx = 1;
        ptSet = [];
        for poseIdx = 1:size(Poses,1)
            
            Hpose = eye(4);
            Hpose(1:3,1:3) = rodrigues(Poses(poseIdx,4:6) );
            Hpose(1:3,4) = Poses(poseIdx,1:3);
  
            for pointIdx = 1:length(targetPts)
                Pt_T = eye(4);
                Pt_T(1:3,1:3) = rodrigues(targetPts(pointIdx,4:6));
                Pt_T(1:3,4) = targetPts(pointIdx, 1:3);
                Pt_R = Hpose * Pt_T;
                Pt_r = [Pt_R(1:3,4)',rodrigues(Pt_R(1:3,1:3))'];               
                ptSet(outIdx,:) = [Pt_r,1];
                outIdx = outIdx + 1;
            end
        end
    end
        

    function [Vopt,optValue] = optimiseRotTrans3D(c0, C_ct,C_re,P_t,options)
        % Nested Function to minimise the error between 2 pt sets that have 
        % relative translation and rotation differences.
        % P_rc = M_rc * C_ct * P_t
        % P_rr = C_re * M_et * P_t
        [Vopt,optValue] = lsqnonlin(@objectiveRT,c0,[],[],options);
        function error = objectiveRT(c0)
            Tcam = c0(1:3);
            Rcam = c0(4:6);
            Trobo = c0(7:9);
            Rrobo = c0(10:12);

            M_et = [Trobo,Rrobo];
            
            M_RC = eye(4);
            M_RC(1:3,1:3) = rodrigues(Rcam);
            M_RC(1:3,4) = Tcam';
            
            P_c = createPtSet(P_t,C_ct); 
            P_rc = M_RC * P_c(:,[1:3,7])';
            P_rr = [];
            for poseIdx = 1:size(C_re,1)
                P_e = createPtSet(P_t,M_et);
                C_RE = eye(4);
                C_RE(1:3,1:3) = rodrigues(C_re(poseIdx,4:6));
                C_RE(1:3,4) = C_re(poseIdx,1:3)';
                
                P_rrIdx = C_RE * P_e(:,[1:3,7])';
                P_rr = [P_rr,P_rrIdx];
            end
            error = error3d(P_rc(1:3,:)',P_rr(1:3,:)');
        end       
    end

    function E = error3d(ptSet1, ptSet2)
        % Function calculates the RMS error between 2 x 3D pt sets
        E = (ptSet1(:,1)-ptSet2(:,1)).^2 + (ptSet1(:,2)-ptSet2(:,2)).^2 + (ptSet1(:,3)-ptSet2(:,3)).^2;
    end

    function [images, poses] = readPoseCSV(poseFile)
        images = strings;
        poses = [];
        Table = readtable(poseFile, 'HeaderLines',1);
        for tableIDX = 1:size(Table,1)
            images(tableIDX,:) = sprintf('IMG__%d',Table{tableIDX,1});
            poses(tableIDX,:) = Table{tableIDX,2:end};
        end
    end
end
