function Ray = D4D_UndistortRay( Ray, CameraModel,Options)
    %% Unpack parameters
    Options = LFDefaultField( 'Options', 'NInverse_Distortion_Iters', 3 );
    
    % Radial distortion
    Nu1 = CameraModel.Distortion(1);
    Nu2 = CameraModel.Distortion(2);
    Nu3 = CameraModel.Distortion(3);
    
    % Tangential distortion
    Nuv4 = CameraModel.Distortion(4);
    Nuv5 = CameraModel.Distortion(5);
    Nuv6 = CameraModel.Distortion(6);
    Nuv7 = CameraModel.Distortion(7);
    Nuv8 = CameraModel.Distortion(8);

    if( length(CameraModel.Distortion) > 8 )
        % Field Curvature
        Nuv1 = CameraModel.Distortion(9);
        Nuv2 = CameraModel.Distortion(10);
        Nuv3 = CameraModel.Distortion(11);
        
        % Astigmatism
        Ntuv1 = CameraModel.Distortion(12);
        
        % Coma
        Nstuv1 = CameraModel.Distortion(13);
        Nstuv2 = CameraModel.Distortion(14);
        
        % Spherical 
        Nst2 = CameraModel.Distortion(15);
        Nst3 = CameraModel.Distortion(16);
    else
        % Radial + nTangential distortion only
        Nuv1 = 0;
        Nuv2 = 0;
        Nuv3 = 0;
        
        Ntuv1 = 0;
        
        Nstuv1 = 0;
        Nstuv2 = 0;
        
        Nst2 = 0;
        Nst3 = 0;
    end

    % Normalised Radial Offsets 

    if( length(CameraModel.Distortion) > 16 )
        K0 = CameraModel.Distortion(17); 
        L0 = CameraModel.Distortion(18);
        S0 = CameraModel.Distortion(19);
        T0 = CameraModel.Distortion(20);
    else
        K0 = 0;
        L0 = 0;
        S0 = 0;
        T0 = 0;
    end
    
    % Normalise coordinate systems at pupil and MLA        
    radiusMLA = CameraModel.NormTerm(1);
    radiusEP = CameraModel.NormTerm(2);
    
%% Calculate normalised coordinates at EP, MLA
    
    
    rayTemp = Ray;
   
    
    for( InverseIters = 1:Options.NInverse_Distortion_Iters )
    
%     while (rayTemp - rayTempK_1) > rayTol
        % Calculate ray positions at EP and MLA from previous estimate of Ray 
        [rayPositionEP,rayPositionMLA] = calcNormRayPosition(CameraModel,rayTemp,K0,L0,S0,T0,radiusMLA,radiusEP);

        % Calculate ray deviation based on previous estimate
        X2 = rayPositionMLA(1,:).^2; % Normalised position at MLA
        Y2 = rayPositionMLA(2,:).^2;
        x2 = rayPositionEP(1,:).^2; % Normalised position at EP
        y2 = rayPositionEP(2,:).^2;
    
        R = sqrt(X2 + Y2); % Radius at Microlens array (k,l)
        r = sqrt(x2 + y2); % Radius at aperture (s,t)
    
        % update estimate based on inverse of distortion model
        %  Add Spherical model: du/(ds + dt) - removed defocus term Nst1
        dTheta_sphere = rayPositionEP(1,:) .* ( Nst2 .* r.^2 + Nst3 .* r.^4);
        dGamma_sphere = rayPositionEP(2,:) .* ( Nst2 .* r.^2 + Nst3 .* r.^4);
    
        % Add radial distortion model: du/du
        dTheta_radDist = rayPositionMLA(1,:) .* ((Nu1 .* R.^2) + (Nu2 .* R.^4) + (Nu3 .* R.^6));
        dGamma_radDist = rayPositionMLA(2,:) .* ((Nu1 .* R.^2) + (Nu2 .* R.^4) + (Nu3 .* R.^6));
    
        % Add field curvature model: du/(ds * du + dv)
        dTheta_fCurve = rayPositionEP(1,:) .* ((Nuv1 .* R.^2) + (Nuv2 .* R.^4) + (Nuv3 .* R.^6));
        dGamma_fCurve = rayPositionEP(2,:) .* ((Nuv1 .* R.^2) + (Nuv2 .* R.^4) + (Nuv3 .* R.^6));
    
        % Add Tangential distortion model: du/du
        dTheta_tang = (Nuv4 .* (R.^2 + (2 .* rayPositionMLA(1,:).^2)) + (2 .* Nuv5 .* rayPositionMLA(1,:) .* rayPositionMLA(2,:))) .* (1 + Nuv6 .* R.^2 + Nuv7 .* R.^4 + Nuv8 .* R.^6);
        dGamma_tang = (Nuv5 .* (R.^2 + (2 .* rayPositionMLA(2,:).^2)) + (2 .* Nuv4 .* rayPositionMLA(1,:) .* rayPositionMLA(2,:))) .* (1 + Nuv6 .* R.^2 + Nuv7 .* R.^4 + Nuv8 .* R.^6);
    
        % Add Astigmatism model: du/(ds + du + dv) - remove Nsuv1
        dTheta_astig = 0; % 3rd order is relative to an axis
        dGamma_astig = Ntuv1 .* rayPositionEP(2,:) .* R.^2;
    
        % Add Coma model: du/(ds + dt + du + dv)
        dTheta_coma = ((Nstuv1 .* 2 .* rayPositionEP(1,:) .* rayPositionEP(2,:)) + (4 .* Nstuv2 .* (x2 + y2) .* rayPositionEP(1,:) .* rayPositionEP(2,:))) .* R;
        dGamma_coma = ((Nstuv1 .* (x2 + (3 .* y2))) + (Nstuv2 .* (x2.^2 + (5 .* x2 .* y2) + (6 .* y2.^2)))) .* R;
    
        % Add ray deviation as sum of individual terms
        dTheta = (dTheta_sphere + dTheta_radDist + dTheta_fCurve + dTheta_tang + dTheta_astig + dTheta_coma);
        dGamma = (dGamma_sphere + dGamma_radDist + dGamma_fCurve + dGamma_tang + dGamma_astig + dGamma_coma);
    
        % Update undistorted ray estimate ( non compounding) 
        rayTemp(3,:) = Ray(3,:) - dTheta;
        rayTemp(4,:) = Ray(4,:) - dGamma;

%         rayTempK_1 = rayTemp;
        
    end
    Ray(3:4,:) = rayTemp(3:4,:);
    clear rayPositionEP rayPositionMLA
end
%---------------------FUNCTIONS--------------------------
function [rayPositionEP,rayPositionMLA] = calcNormRayPosition(CameraModel,Ray,K0,L0,S0,T0,radiusMLA,radiusEP)
    % Normalise pupil and Offset aperture position 
    rayPositionEP = Ray(1:2,:) ./ radiusEP;
    rayPositionEP = bsxfun(@minus, rayPositionEP, [S0;T0]); 
    % Calculate Ray position at MLA
    RayMLA = CameraModel.EstInterInvH * Ray;
    % Remove offset from position at microlens (Difference between optical centre and centre of radial distortion
    rayPositionMLA = RayMLA(1:2,:) ./ radiusMLA; % Normalise both axes to same scale
    rayPositionMLA = bsxfun(@minus, rayPositionMLA, [K0;L0]); %centering terms not presently used
end