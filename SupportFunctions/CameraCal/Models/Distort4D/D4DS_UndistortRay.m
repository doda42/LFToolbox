function Ray = D4D_UndistortRay( Ray, CameraModel, Options )

Options = LFDefaultField( 'Options', 'NInverse_Distortion_Iters', 3 );
Options.NInverse_Distortion_Iters = 10;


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
kMax = CameraModel.NormTerm(3);


% Radial distortion
Nu1 = CameraModel.Distortion(1);
Nu2 = CameraModel.Distortion(2);
Nu3 = CameraModel.Distortion(3);

% Normalise pupil and Offset aperture position - not currently used
rayPosition = Ray(1:2,:) ./ sMax;
rayPosition = bsxfun(@minus, rayPosition, [S0;T0]); 

% Initialise to distorted input ray
rayUndistEst = Ray;
rayDirectionDist = rayUndistEst(3:4,:);

% Calculate Ray position at MLA
fieldPositionEst = calcFieldPosition(CameraModel,rayUndistEst,K0,L0,kMax);

% Iterative recovery of fieldPosition (R) and calculation of undistorted rayDirection
for( InverseIters = 1:Options.NInverse_Distortion_Iters )
      
    % Calculate new position of ray at MLA
    X2 = fieldPositionEst(1,:).^2; % position at microlens array
    Y2 = fieldPositionEst(2,:).^2;
%     x2 = rayPosition(1,:).^2; % position at aperture (Exit pupil)
%     y2 = rayPosition(2,:).^2;

    RdEst = sqrt(X2 + Y2); % Radius at Microlens array (k,l)
%     r = sqrt(x2 + y2); % Radius at aperture (s,t)

    % Update ray direction estimate ( non compounding)
    rayUndistEst(3,:) = rayDirectionDist(1,:) ./ (1 +(Nu1 .* RdEst.^2) + (Nu2 .* RdEst.^4) + (Nu3 .* RdEst.^6));
    rayUndistEst(4,:) = rayDirectionDist(2,:) ./ (1 +(Nu1 .* RdEst.^2) + (Nu2 .* RdEst.^4) + (Nu3 .* RdEst.^6));
    
    % Update fieldPosition estimate based as new ray directions    
    fieldPositionEst = calcFieldPosition(CameraModel,rayUndistEst,K0,L0,kMax);
    
  disp(InverseIters);
 
  fprintf('Max fieldPosX:'); disp(max(fieldPositionEst(1,:)));
  fprintf('Max fieldPosY:'); disp(max(fieldPositionEst(2,:)));

  fprintf('Max rayDirX:'); disp(max(rayUndistEst(3,:)));
  fprintf('Max rayDirY:'); disp(max(rayUndistEst(4,:)));
   
end
Ray(3:4,:) = rayUndistEst(3:4,:);
clear rayDirection 

function fieldPosition = calcFieldPosition(CameraModel,Ray,K0,L0,kMax)
% Calculate Ray position at MLA
RayMLA = CameraModel.EstInterInvH * Ray;
% Remove offset from position at microlens (Difference between optical centre and centre of radial distortion
fieldPosition = RayMLA(1:2,:) ./ kMax; % Normalise both axes to same scale
fieldPosition = bsxfun(@minus, fieldPosition, [K0;L0]); %centering terms not presently used


