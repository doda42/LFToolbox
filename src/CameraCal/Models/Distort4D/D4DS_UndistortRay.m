function rayUndistEst = D4DS_UndistortRay( distRay, CameraModel, Options )

Options = LFDefaultField( 'Options', 'NInverse_Distortion_Iters', 3 );
Options.NInverse_Distortion_Iters = 6;

% Normalise coordinate systems at pupil and MLA        
sMax = CameraModel.NormTerm(1);
kMax = CameraModel.NormTerm(3);

% Radial distortion
Nu1 = CameraModel.Distortion(1);
Nu2 = CameraModel.Distortion(2);
Nu3 = CameraModel.Distortion(3);

% Spherical 
Nst2 = CameraModel.Distortion(4);
Nst3 = CameraModel.Distortion(5);


% Normalised Radial Offsets 

if( length(CameraModel.Distortion) > 3 )
    K0 = CameraModel.Distortion(6); 
    L0 = CameraModel.Distortion(7);
    S0 = CameraModel.Distortion(8);
    T0 = CameraModel.Distortion(9);
else
    K0 = 0;
    L0 = 0;
    S0 = 0;
    T0 = 0;
end

% Normalise pupil and Offset aperture position - not currently used
rayPosition = distRay(1:2,:) ./ sMax;
rayPosition = bsxfun(@minus, rayPosition, [S0;T0]); 

% Initialise to distorted input ray
rayUndistEst = distRay;
rayDirectionDist = rayUndistEst(3:4,:);

% Calculate Ray position at MLA
fieldPositionEst = calcFieldPosition(CameraModel,rayUndistEst,K0,L0,kMax);

% Iterative recovery of fieldPosition (R) and calculation of undistorted rayDirection
for( InverseIters = 1:Options.NInverse_Distortion_Iters )
      
    % Calculate new position of ray at MLA
    X2 = fieldPositionEst(1,:).^2; % position at microlens array
    Y2 = fieldPositionEst(2,:).^2;
    x2 = rayPosition(1,:).^2; % position at aperture (Exit pupil)
    y2 = rayPosition(2,:).^2;

    RdEst = sqrt(X2 + Y2); % Radius at Microlens array (k,l)
    r = sqrt(x2 + y2); % Radius at aperture (s,t)

    % Calculate radial distortion contribution
    dTheta_radDist = (1 + (Nu1 .* RdEst.^2) + (Nu2 .* RdEst.^4) + (Nu3 .* RdEst.^6));
    dGamma_radDist = (1 + (Nu1 .* RdEst.^2) + (Nu2 .* RdEst.^4) + (Nu3 .* RdEst.^6));
        
    %  Calculate Spherical aberration contribution
    dTheta_sphere = rayPosition(1,:) .* ( Nst2 .* r.^2 + Nst3 .* r.^4);
    dGamma_sphere = rayPosition(2,:) .* ( Nst2 .* r.^2 + Nst3 .* r.^4);
    
    % Update ray direction estimate ( non compounding)
    rayUndistEst(3,:) = rayDirectionDist(1,:) ./ (dTheta_radDist + dTheta_sphere);
    rayUndistEst(4,:) = rayDirectionDist(2,:) ./ (dGamma_radDist + dGamma_sphere);
    
    % Update fieldPosition estimate based as new ray directions    
    fieldPositionEst = calcFieldPosition(CameraModel,rayUndistEst,K0,L0,kMax);
    
    disp(InverseIters);
 
    fprintf('Max fieldPosX:'); disp(max(fieldPositionEst(1,:)));
    fprintf('Max fieldPosY:'); disp(max(fieldPositionEst(2,:)));
    
    fprintf('Max rayDirX:'); disp(max(rayUndistEst(3,:)));
    fprintf('Max rayDirY:'); disp(max(rayUndistEst(4,:)));
   
end

% Return final estimate of rayUndistEst;
clear rayDirection 

function fieldPosition = calcFieldPosition(CameraModel,Ray,K0,L0,kMax)
% Calculate Ray position at MLA
RayMLA = CameraModel.EstInterInvH * Ray;
% Remove offset from position at microlens (Difference between optical centre and centre of radial distortion
fieldPosition = RayMLA(1:2,:) ./ kMax; % Normalise both axes to same scale
fieldPosition = bsxfun(@minus, fieldPosition, [K0;L0]); %centering terms not presently used


