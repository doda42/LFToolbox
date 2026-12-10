function CurrRay = D4D_CalcRayPosition(CameraModel,Ray,K0,L0,S0,T0,radiusMLA,radiusEP)
    rayDirection = Ray(3:4,:);
    %Normalise pupil and Offset aperture position 
    rayPositionEP = Ray(1:2,:) ./ radiusEP;
    rayPositionEP = bsxfun(@minus, rayPositionEP, [S0;T0]); 
    % Calculate Ray position at MLA
    RayMLA = CameraModel.EstInterInvH * Ray;
    % Remove offset from position at microlens (Difference between optical centre and centre of radial distortion
    rayPositionMLA = RayMLA(1:2,:) ./ radiusMLA; % Normalise both axes to same scale
    rayPositionMLA = bsxfun(@minus, rayPositionMLA, [K0;L0]); %centering terms not presently used
    % Calculate ray deviation based on previous estimate
    X2 = rayPositionMLA(1,:).^2; % Normalised position at MLA
    Y2 = rayPositionMLA(2,:).^2;
    x2 = rayPositionEP(1,:).^2; % Normalised position at EP
    y2 = rayPositionEP(2,:).^2;

    R = sqrt(X2 + Y2); % Radius at Microlens array (k,l)
    r = sqrt(x2 + y2); % Radius at aperture (s,t)
    CurrRay = {rayDirection, rayPositionEP, rayPositionMLA, X2, Y2, x2, y2, R, r};
end