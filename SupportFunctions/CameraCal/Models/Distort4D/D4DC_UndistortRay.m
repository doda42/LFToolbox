function rayUndistEst = D4DC_UndistortRay( distRay, CameraModel, Options )

% Options = LFDefaultField( 'Options', 'NInverse_Distortion_Iters', 3 );
Options.NInverse_Distortion_Iters = 6;

% Radial distortion
Nu1 = CameraModel.Distortion(1);
Nu2 = CameraModel.Distortion(2);
Nu3 = CameraModel.Distortion(3);

% Spherical aberration
Nst2 = CameraModel.Distortion(4);
Nst3 = CameraModel.Distortion(5);

% Field Curvature
Nuv1 = CameraModel.Distortion(6);
Nuv2 = CameraModel.Distortion(7);
Nuv3 = CameraModel.Distortion(8);

% Tangential distortion
Nuv4 = CameraModel.Distortion(9);
Nuv5 = CameraModel.Distortion(10);
Nuv6 = CameraModel.Distortion(11);
Nuv7 = CameraModel.Distortion(12);
Nuv8 = CameraModel.Distortion(13);

% Astigmatism
Ntuv1 = CameraModel.Distortion(14);

% Coma
Nstuv1 = CameraModel.Distortion(15);
Nstuv2 = CameraModel.Distortion(16);

% Normalised Radial Offsets 

if( length(CameraModel.Distortion) > 16 )
    K0 = CameraModel.Distortion(17); 
    L0 = CameraModel.Distortion(18);
    S0 = CameraModel.Distortion(19);
    T0 = CameraModel.Distortion(10);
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

rMax = sqrt(sMax^2 + tMax^2);
RMax = sqrt(kMax^2 + lMax^2);

% Normalise pupil and ffset EP position
rayPosition = distRay(1:2,:) ./ rMax;
rayPosition = bsxfun(@minus, rayPosition, [S0;T0]); 

% Initialise to distorted input ray
rayUndistEst = distRay;
rayDirectionDist = rayUndistEst(3:4,:);

% Calculate Ray position at MLA
fieldPositionEst = calcFieldPosition(CameraModel,rayUndistEst,K0,L0,RMax);

% Iterative recovery of fieldPosition (R) and calculation of undistorted rayDirection
for( InverseIters = 1:Options.NInverse_Distortion_Iters )
     
    % Calculate new position of ray at MLA
    X2 = fieldPositionEst(1,:).^2; % position at microlens array
    Y2 = fieldPositionEst(2,:).^2;
    x2 = rayPosition(1,:).^2; % position at aperture EP
    y2 = rayPosition(2,:).^2;
    
    RdEst = sqrt(X2 + Y2); % Radius at Microlens array (k,l)
    r = sqrt(x2 + y2); % Radius at aperture (s,t)
    

    % Calculate radial distortion contribution
    dTheta_radDist = (1 + (Nu1 .* RdEst.^2) + (Nu2 .* RdEst.^4) + (Nu3 .* RdEst.^6));
    dGamma_radDist = (1 + (Nu1 .* RdEst.^2) + (Nu2 .* RdEst.^4) + (Nu3 .* RdEst.^6));
        
    %  Calculate Spherical aberration contribution (Does not currently
    %  update x and y)
    dTheta_sphere = rayPosition(1,:) .* ( Nst2 .* r.^2 + Nst3 .* r.^4);
    dGamma_sphere = rayPosition(2,:) .* ( Nst2 .* r.^2 + Nst3 .* r.^4);
    
    % Add Field curvature model: du/(ds * du + dv)
    dTheta_fCurve = rayPosition(1,:) .* ((Nuv1 .* RdEst.^2) + (Nuv2 .* RdEst.^4) + (Nuv3 .* RdEst.^6));
    dGamma_fCurve = rayPosition(2,:) .* ((Nuv1 .* RdEst.^2) + (Nuv2 .* RdEst.^4) + (Nuv3 .* RdEst.^6));

    % Add Tangential distortion model: du/du
    dTheta_tang = (Nuv4 .* (RdEst.^2 + (2 .* fieldPositionEst(1,:).^2)) + (2 .* Nuv5 .* fieldPositionEst(1,:) .* fieldPositionEst(2,:))) .* (1 + Nuv6 .* RdEst.^2 + Nuv7 .* RdEst.^4 + Nuv8 .* RdEst.^6);
    dGamma_tang = (Nuv5 .* (RdEst.^2 + (2 .* fieldPositionEst(2,:).^2)) + (2 .* Nuv4 .* fieldPositionEst(1,:) .* fieldPositionEst(2,:))) .* (1 + Nuv6 .* RdEst.^2 + Nuv7 .* RdEst.^4 + Nuv8 .* RdEst.^6);

    % Add Astigmatism model: du/(ds + du + dv) - remove Nsuv1
    dTheta_astig = 0; % 3rd order is relative to an axis
    dGamma_astig = Ntuv1 .* rayPosition(2,:) .* RdEst.^2;

    % Add Coma model: du/(ds + dt + du + dv)
    dTheta_coma = ((Nstuv1 .* 2 .* rayPosition(1,:) .* rayPosition(2,:)) + (4 .* Nstuv2 .* (x2 + y2) .* rayPosition(1,:) .* rayPosition(2,:))) .* RdEst;
    dGamma_coma = ((Nstuv1 .* (x2 + (3 .* y2))) + (Nstuv2 .* (x2.^2 + (5 .* x2 .* y2) + (6 .* y2.^2)))) .* RdEst;

    % Update ray direction estimate (non compounding)
    rayUndistEst(3,:) = rayDirectionDist(1,:) ./ (dTheta_radDist + dTheta_sphere + dTheta_fCurve + dTheta_tang + dTheta_astig + dTheta_coma);
    rayUndistEst(4,:) = rayDirectionDist(2,:) ./ (dGamma_radDist + dGamma_sphere + dGamma_fCurve + dGamma_tang + dGamma_astig + dGamma_coma);
    
    
    % REMOVE
%     maxRdK_1 = max(sqrt(fieldPositionEst(1,:).^2 +  fieldPositionEst(2,:).^2));
    
    
    % Update fieldPosition estimate based on new ray directions    
    fieldPositionEst = calcFieldPosition(CameraModel,rayUndistEst,K0,L0,RMax);
    % REMOVE
%     maxRdK = max(sqrt(fieldPositionEst(1,:).^2 +  fieldPositionEst(2,:).^2));

    
%     % REMOVE
%   disp(InverseIters);
%   rDelta = maxRdK - maxRdK_1;
%   fprintf('R - Time K:'); disp(maxRdK);
%   fprintf('R - Time K-1:'); disp(maxRdK_1);
%   fprintf('Delta:'); disp(rDelta);
%   
%   fprintf('Max rayDirX:'); disp(max(rayUndistEst(3,:)));
%   fprintf('Max rayDirY:'); disp(max(rayUndistEst(4,:)));
   
end

% Return final estimate of rayUndistEst;

% TODO: Check which variables to clear below, remove diagnostics and
% iteration. Potentially change to while(deltaR > Rtol && iter < maxIter) type loop with
% maximum itereration to prevent endless loop. Delta R currently is < e-4
% at 6 iterations, often e-6

clear fieldPositionEst distRay rayPosition 

function fieldPosition = calcFieldPosition(CameraModel,Ray,K0,L0,RMax)
% Calculate Ray position at MLA
RayMLA = CameraModel.EstInterInvH * Ray;
% Remove offset from position at microlens (Difference between optical centre and centre of radial distortion
fieldPosition = RayMLA(1:2,:) ./ RMax; % Normalise both axes to same scale
fieldPosition = bsxfun(@minus, fieldPosition, [K0;L0]); %centering terms not presently used


