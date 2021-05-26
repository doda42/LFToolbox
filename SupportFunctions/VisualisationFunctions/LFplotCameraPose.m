function LFplotCameraPose(PoseV,DrawFrameSizeMult, BaseColour )
    % Function draws coordinates system origin and axis (TODO) to current figure
    % handle 
    % INPUTS: 1x6 pose vector [X,Y,Z,xRot,yRot,zRot]
    %         Optional: frame size (INT), frame base colour [R,G,B]

    DrawFrameSizeMult = LFDefaultVal( 'DrawFrameSizeMult', 1 );
    BaseColour = LFDefaultVal( 'BaseColour', [1,0,0] );

    % Establish an appropriate scale for the drawing
    AutoDrawScale = PoseV(1:3);
    AutoDrawScale = AutoDrawScale(:);
    AutoDrawScale = (max(AutoDrawScale) - min(AutoDrawScale))/10;
    if AutoDrawScale == 0
        AutoDrawScale = 0.1;
    end

    % Create CS frame
    BaseFrame = ([0 1 0 0 0 0; 0 0 0 1 0 0; 0 0 0 0 0 1]);
    DrawFrameMed = [AutoDrawScale * DrawFrameSizeMult * BaseFrame; ones(1,6)];
    DrawFrameLong = [AutoDrawScale*3/2 * DrawFrameSizeMult * BaseFrame; ones(1,6)];
    % Convert pose to homogeneous matrix
    H = eye(4);
    H(1:3,1:3) = rodrigues(PoseV(4:6) );
    H(1:3,4) = PoseV(1:3);
    % Apply transform to Pose CS frame
    PoseFrameMed = H * DrawFrameMed(:,1:4); 
    PoseFrameLong = H * DrawFrameLong(:,5:6);
    % Apply transform to Pose CS origin
    PoseOrigin = H * eye(4);
    PoseOrigin = PoseOrigin(1:3,4)';
    % Plot axes
%     plot3( PoseOrigin(1), PoseOrigin(2), PoseOrigin(3),'k*'); hold on   
    plot3( PoseFrameMed(1,:), PoseFrameMed(2,:), PoseFrameMed(3,:), '-', 'color', BaseColour.*0.5, 'LineWidth',1 );   
    plot3( PoseFrameLong(1,:), PoseFrameLong(2,:), PoseFrameLong(3,:), '-', 'color', BaseColour, 'LineWidth',1 );

end