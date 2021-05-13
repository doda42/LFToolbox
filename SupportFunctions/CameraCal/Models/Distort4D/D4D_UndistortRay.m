function Ray = D4D_UndistortRay( Ray, CameraModel, Options )

Options = LFDefaultField( 'Options', 'NInverse_Distortion_Iters', 3 );

% Normalised Radial Offsets for pupil decentring (No basis in
        % theory)
        % Normalised Radial Offsets for Radial distortion 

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
sMax = CameraModel.NormTerm(1);
tMax = CameraModel.NormTerm(2);
kMax = CameraModel.NormTerm(3);
lMax = CameraModel.NormTerm(4);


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

distortedDirection = Ray(3:4,:);

% Iterative recovery of unknown radial terms r and R

for( InverseIters = 1:Options.NInverse_Distortion_Iters )
    
    % Calculate Ray position at MLA
    RayMLA = CameraModel.EstInterInvH * Ray;

    % Remove offset from position at microlens (Difference between optical centre and centre of radial distortion
    fieldPosition = RayMLA(1:2,:) ./ kMax; % Normalise both axes to same scale
    fieldPosition = bsxfun(@minus, fieldPosition, [K0;L0]); %centering terms not presently used

    % Normalise pupil and Offset aperture position 
    rayPosition = Ray(1:2,:) ./ sMax;
    rayPosition = bsxfun(@minus, rayPosition, [S0;T0]); 

    rayDirection = Ray(3:4,:);

    X2 = fieldPosition(1,:).^2; % position at microlens array
    Y2 = fieldPosition(2,:).^2;
    x2 = rayPosition(1,:).^2; % position at aperture (Exit pupil)
    y2 = rayPosition(2,:).^2;

    R = sqrt(X2 + Y2); % Radius at Microlens array (k,l)
    r = sqrt(x2 + y2); % Radius at aperture (s,t)

    % update estimate based on inverse of distortion model
    %  Add Spherical model: du/(ds + dt) - removed defocus term Nst1
    dTheta_sphere = rayPosition(1,:) .* ( Nst2 .* r.^2 + Nst3 .* r.^4);
    dGamma_sphere = rayPosition(2,:) .* ( Nst2 .* r.^2 + Nst3 .* r.^4);

    % Add radial distortion model: du/du
    dTheta_radDist = fieldPosition(1,:) .* ((Nu1 .* R.^2) + (Nu2 .* R.^4) + (Nu3 .* R.^6));
    dGamma_radDist = fieldPosition(2,:) .* ((Nu1 .* R.^2) + (Nu2 .* R.^4) + (Nu3 .* R.^6));

    % Add field curvature model: du/(ds * du + dv)
    dTheta_fCurve = rayPosition(1,:) .* ((Nuv1 .* R.^2) + (Nuv2 .* R.^4) + (Nuv3 .* R.^6));
    dGamma_fCurve = rayPosition(2,:) .* ((Nuv1 .* R.^2) + (Nuv2 .* R.^4) + (Nuv3 .* R.^6));

    % Add Tangential distortion model: du/du
    dTheta_tang = (Nuv4 .* (R.^2 + (2 .* fieldPosition(1,:).^2)) + (2 .* Nuv5 .* fieldPosition(1,:) .* fieldPosition(2,:))) .* (1 + Nuv6 .* R.^2 + Nuv7 .* R.^4 + Nuv8 .* R.^6);
    dGamma_tang = (Nuv5 .* (R.^2 + (2 .* fieldPosition(2,:).^2)) + (2 .* Nuv4 .* fieldPosition(1,:) .* fieldPosition(2,:))) .* (1 + Nuv6 .* R.^2 + Nuv7 .* R.^4 + Nuv8 .* R.^6);

    % Add Astigmatism model: du/(ds + du + dv) - remove Nsuv1
    dTheta_astig = 0; % 3rd order is relative to an axis
    dGamma_astig = Ntuv1 .* rayPosition(2,:) .* R.^2;

    % Add Coma model: du/(ds + dt + du + dv)
    dTheta_coma = ((Nstuv1 .* 2 .* rayPosition(1,:) .* rayPosition(2,:)) + (4 .* Nstuv2 .* (x2 + y2) .* rayPosition(1,:) .* rayPosition(2,:))) .* R;
    dGamma_coma = ((Nstuv1 .* (x2 + (3 .* y2))) + (Nstuv2 .* (x2.^2 + (5 .* x2 .* y2) + (6 .* y2.^2)))) .* R;

    % Add ray deviation as sum of individual terms
    rayDirection(1,:) = rayDirection(1,:) - (dTheta_sphere + dTheta_radDist + dTheta_fCurve + dTheta_tang + dTheta_astig + dTheta_coma);
    rayDirection(2,:) = rayDirection(2,:) - (dGamma_sphere + dGamma_radDist + dGamma_fCurve + dGamma_tang + dGamma_astig + dGamma_coma);

    % NOTE: This is copied directly from D2D, may require changes
%     Ray(3:4,:) = distortedDirection ./ repmat((rayDirection),2,1);
    Ray(3:4,:) = distortedDirection ./ rayDirection;
end
clear rayDirection DesiredDirection
