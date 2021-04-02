function optC_cr = LFoptimiseEstimatedPoses(CalVisOptions, CalInfo, DrawFrameSizeMult, BaseColour )

    %---Defaults---
%     CalOptions = LFDefaultField( 'CalOptions', 'CalInfoFname', 'CalInfo.json' );
    DrawFrameSizeMult = LFDefaultVal( 'DrawFrameSizeMult', 1 );
    BaseColour = LFDefaultVal( 'BaseColour', [1,0,0] );

    poseFile = CalVisOptions.poseFile;

    %---
%     CalOptions = CalInfo.CalOptions;
    EstCamPosesV = CalInfo.EstCamPosesV;
    NcamPoses = size(EstCamPosesV,1);
    % Establish an appropriate scale for the drawing
    AutoDrawScale = EstCamPosesV(:,1:3);
    AutoDrawScale = AutoDrawScale(:);
    AutoDrawScale = (max(AutoDrawScale) - min(AutoDrawScale))/10;

    %---Draw cameras---
    BaseFrame = ([0 1 0 0 0 0; 0 0 0 1 0 0; 0 0 0 0 0 1]);
    DrawFrameMed = [AutoDrawScale * DrawFrameSizeMult * BaseFrame; ones(1,6)];
    DrawFrameLong = [AutoDrawScale*3/2 * DrawFrameSizeMult * BaseFrame; ones(1,6)];
%% Calculate camera pts in robot frame
    % Initialise transform vector between camera and robot CS
    % Format: [X, Y, Z, theta_X, theta_Y, theta_Z] 
    switch CalVisOptions.tableNumber
        case 'table1' % 30_Hyp1  
            C_cr = [0,-0.925,0.310,-pi/2,0,0];
        case 'table2' % 30_Hyp2% 30_21_2000,
            C_cr = [0,-1.075,0.310,-pi/2,0,0];
        case 'table3'  % 55_hyp, 55_40_200 
            C_cr = [0.450,-1.075,0.475,-pi/2,0,0];
        case 'table4' % 150_84_100
            C_cr = [0.450,-1.550,0.585,-pi/2,0,0];
        case 'tripod' % 150_200_600
            C_cr = [0.420,-2.985,0.5300,-pi/2,0,0];
    end
    
% C_cr = [0,0,0,-pi/2,0,0];
    % Initialise transform vector between target and end effector CS
    C_et = [-0.05115, 0.1125,0.006,-pi,0,0];
    

    %% Create target frame set P^T_i,j
    %---read file---
    [RoboImages, RoboPoses] = readPoseCSV(poseFile);
    NroboPoses = size(RoboPoses,1);
%todo: call target making function
    iSpace = 0.0161;
    jSpace = 0.0159;
    iMax = 8;
    jMax = 5;

    P_t = zeros(iMax*jMax,6);

    idx = 1;
    for i = 1:iMax
        for j = 1:jMax
            P_t(idx,1:3) = [(i-1) * iSpace,(j-1) * jSpace,0];
            idx = idx + 1;
        end
    end

    

%% Non linear optimisation
     % set initial estimates
%      c0 = [C_cr,C_et];
    c0 = [C_cr];
    options = optimoptions('lsqnonlin','Display','final');

    % Function to start optimiser
    optC_cr = optimiseRotTrans3D(c0,EstCamPosesV,RoboPoses,options);
%      optC_cr = c0;
    if length(optC_cr) == 6
        optTrobo = C_et(1:3);
        optRrobo = C_et(4:6);
    else
        optTrobo = optC_cr(7:9);
        optRrobo = optC_cr(10:12);
    end
    
    optTcam = optC_cr(1:3);
    optRcam = optC_cr(4:6);
    

    % Report results
    optTcam
    disp(C_cr(1:3))
    diffTcam = optTcam - C_cr(1:3)
    
    optRcam
    disp(C_cr(4:6))
    diffRcam = optRcam - C_cr(4:6)
    
    optTrobo
    disp(C_et(1:3))
    diffTrobo = optTrobo - C_et(1:3)
    
    optRrobo
    disp(C_et(4:6))
    diffRrobo = optRrobo - C_et(4:6)
    


%% Generate output plots
    LFFigure;
    plot3(0,0,0, 'k+','MarkerSize',20);hold on
    plot3(optTcam(1),optTcam(2),optTcam(3),'r+','MarkerSize',20)
    plot3(C_cr(1),C_cr(2),C_cr(3),'k*','MarkerSize',20)

    
    
    % Create transform matrix between camera and robot CS
    C_CR = eye(4);
    C_CR(1:3,1:3) = rodrigues(optRcam);
    C_CR(1:3,4) = optTcam;

    P_cr = zeros(size(EstCamPosesV,1),3);
    
    % Create transform matrix between end effector and target CS
    C_ET = eye(4);
    C_ET(1:3,1:3) = rodrigues(optRrobo);
    C_ET(1:3,4) = optTrobo;

    P_tr = zeros(iMax*jMax,3,NroboPoses);


    for n = 1:NcamPoses 
        % Find transform from pose estimate
        H = eye(4);
        H(1:3,1:3) = rodrigues(EstCamPosesV(n,4:6) );
        H(1:3,4) = EstCamPosesV(n,1:3);
        % Apply transform to CS frame  
        CS_CR = C_CR * H * DrawFrameMed(:,1:4); 
        CS_CR2 = C_CR * H * DrawFrameLong(:,5:6);
        % Plot CS origin
        P_CR = C_CR * H * eye(4);
        P_cr(n,:) = P_CR(1:3,4)';
        % Plot axes
        plot3(P_cr(n,1),P_cr(n,2),P_cr(n,3),'k*'); hold on   
        plot3( CS_CR(1,:), CS_CR(2,:), CS_CR(3,:), '-', 'color', BaseColour.*0.5, 'LineWidth',2 );   
        plot3( CS_CR2(1,:), CS_CR2(2,:), CS_CR2(3,:), '-', 'color', BaseColour, 'LineWidth',2 );
    
        C_re = RoboPoses(n,:);
        % Convert to rotation matrix
        C_RE = eye(4);
        C_RE(1:3,1:3) = rodrigues(C_re(4:6));
        C_RE(1:3,4) = C_re(1:3);
        % Initialise output matrix


        for i = 1:length(P_t)
            P_T = eye(4);
            P_T(1:3,1:3) = rodrigues(P_t(i,4:6));
            P_T(1:3,4) = P_t(i, 1:3);
            P_R =  C_RE * C_ET * P_T;
            P_tr(i,:,n) = P_R(1:3,4)';

        end

        % Plot results
        plot3(P_tr(1,1,n),P_tr(1,2,n),P_tr(1,3,n),'r*'); 
        plot3(P_tr(:,1,n),P_tr(:,2,n),P_tr(:,3,n),'bo');
        text(P_tr(1,1,n),P_tr(1,2,n),P_tr(1,3,n), RoboImages(n),'Color','red','FontSize',14,'Interpreter', 'latex');
    end
axis equal
grid on
xlabel('x')
ylabel('y')
zlabel('z')

    %% Determine absolute 3D error between robot TL corner and Camera TL corner
    camPts = P_cr;
    roboPts = squeeze(P_tr(1,:,:))';
    E = error3dRMS(camPts, roboPts)
    % Error relative to depth of point in camera frame 
    depthError = E./(optTcam(2) - roboPts(:,2))*100;
    meanError = mean(E)
    meanDepthError = mean(depthError)
    medianError = median(E)
    stdError = std(E)
    
    figure;
    plot((optTcam(2) - roboPts(:,2)), depthError,'r*');
    
    [R,P] = corrcoef((optTcam(2) - roboPts(:,2)), depthError);
    mdl = fitlm((optTcam(2) - roboPts(:,2)), depthError);
    xlabel('Point depth - m')
    ylabel('Relative error - %')
% end
%% Functions


    function [Vopt,optValue] = optimiseRotTrans3D(c0, pointsIn,pointsCompare,options)
        % Nested Function to minimse the error between 2 pt sets that have 
        % relative translation and rotation differences. 
        [Vopt,optValue] = lsqnonlin(@objectiveRT,c0,[],[],options);
        function error = objectiveRT(c0)
            Tcam = c0(1:3);
            Rcam = c0(4:6);
            if length(c0) == 12
                Trobo = c0(7:9);
                Rrobo = c0(10:12);
            else
                Trobo = [-0.05115, 0.1125,0.006];
                Rrobo = [-pi,0,0];  
            end

            PtEstCam = rotTransCamPts(pointsIn,Tcam,Rcam);
            PtEstRobo = rotTransRoboPts(pointsCompare,Trobo,Rrobo);

            error = error3dRMS(PtEstCam,PtEstRobo);

        end
    end

    function [pointsOut,rotOut] = rotTransCamPts(ptsIn,Tvec,Rvec)
        % Function applies 3D rotation and translation to pt set
        C = eye(4);
        C(1:3,1:3) = rodrigues(Rvec);
        C(1:3,4) = Tvec';

        pointsOut = zeros(size(ptsIn,1),3);
        rotOut = zeros(size(ptsIn,1),3);


        for poseIdx = 1:size(ptsIn, 1) 
            % Find transform from pose estimate
            Hcam = eye(4);
            Hcam(1:3,1:3) = rodrigues(ptsIn(poseIdx,4:6) );
            Hcam(1:3,4) = ptsIn(poseIdx,1:3);
            % Apply transform to CS origin    
            P_C = C * Hcam * eye(4); 
            pointsOut(poseIdx,:) = P_C(1:3,4)';
            rotOut(poseIdx,:) = rodrigues(P_C(1:3,1:3))';
        end  
    end
    function [pointsOut,rotOut] = rotTransRoboPts(ptsIn,Tvec,Rvec)
        % Function applies 3D rotation and translation to pt set
        C_ETest = eye(4);
        C_ETest(1:3,1:3) = rodrigues(Rvec);
        C_ETest(1:3,4) = Tvec';

        pointsOut = zeros(size(ptsIn,1),3);
        rotOut = zeros(size(ptsIn,1),3);

        

        for poseIdx = 1:size(ptsIn, 1) 
            % Find transform from pose estimate
            C_REst = eye(4);
            C_REst(1:3,1:3) = rodrigues(ptsIn(poseIdx,4:6) );
            C_REst(1:3,4) = ptsIn(poseIdx,1:3);
            % Apply transform to CS origin    
            P_Rest = C_REst * C_ETest * eye(4); 
            pointsOut(poseIdx,:) = P_Rest(1:3,4)';
            rotOut(poseIdx,:) = rodrigues(P_Rest(1:3,1:3))';
        end  

    end
    function E = error3dRMS(ptSet1, ptSet2)
        % Function calculates the RMS error between 2 x 3D pt sets
        E = sqrt((ptSet1(:,1)-ptSet2(:,1)).^2 + (ptSet1(:,2)-ptSet2(:,2)).^2 + (ptSet1(:,3)-ptSet2(:,3)).^2);

    end

    function cosD =  cosDist3d(v1,v2)
        cosD =  1 - dot(v1,v2)/norm(v1)/norm(v2);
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
