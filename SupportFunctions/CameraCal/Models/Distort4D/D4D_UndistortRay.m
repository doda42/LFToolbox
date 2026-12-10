% D4D_UndistortRay - remove the 4D distortion model from rays
%
% Usage:
%     Ray = D4D_UndistortRay( Ray, CameraModel, CalOptions )
%
% Undistortion hook for the 4D distortion models, set up by LFSetupCalModel; the inverse of
% D4D_DistortRay, found by fixed-point iteration: CalOptions.NInverse_Distortion_Iters iterations,
% default 3. Rays are returned unchanged when CameraModel.Distortion is empty.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: D4D_DistortRay, D4D_ApplyDistortion, D4D_CalcRayPosition, LFSetupCalModel

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer
% 2026: no distortion estimate leaves rays unchanged

function Ray = D4D_UndistortRay( Ray, CameraModel, CalOptions )

if( isempty(CameraModel.Distortion) )
    return;  % no distortion estimate yet, e.g. straight after initialisation
end

CalOptions = LFDefaultField( 'CalOptions', 'NInverse_Distortion_Iters', 3 );

% Centring offsets
if( any(strcmp(CalOptions.DistortionModel.ModelsToOpt, 'cen')) )
    K0 = CameraModel.Distortion(1);
    L0 = CameraModel.Distortion(2);
    S0 = CameraModel.Distortion(3);
    T0 = CameraModel.Distortion(4);
else
    K0 = 0;
    L0 = 0;
    S0 = 0;
    T0 = 0;
end

% Normalising radii at the microlens array and entrance pupil
RadiusMLA = CameraModel.NormTerm(1);
RadiusEP = CameraModel.NormTerm(2);

RayEst = Ray;
for( InverseIters = 1:CalOptions.NInverse_Distortion_Iters )
    % Distortion at the current estimate of the undistorted ray
    CurRay = D4D_CalcRayPosition( CameraModel, RayEst, K0, L0, S0, T0, RadiusMLA, RadiusEP );
    [dTheta, dGamma] = D4D_ApplyDistortion( CalOptions.DistortionModel.ModelsToOpt, CameraModel.Distortion, CurRay );

    % Update the estimate, always from the distorted ray
    RayEst(3,:) = Ray(3,:) - dTheta;
    RayEst(4,:) = Ray(4,:) - dGamma;
end
Ray(3:4,:) = RayEst(3:4,:);
end
