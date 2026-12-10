% D4D_DistortRay - apply the 4D distortion model to rays
%
% Usage:
%     Ray = D4D_DistortRay( Ray, CameraModel, CalOptions )
%
% Distortion hook for the 4D distortion models ('2DRadCen', '2DRadTanCen', '4DComplex'), set up by
% LFSetupCalModel. Ray holds [s,t,u,v,1] rays as column vectors; the ray directions u,v are distorted
% based on where each ray crosses the entrance pupil and the microlens array. Rays are returned
% unchanged when CameraModel.Distortion is empty.
%
%     Distortion vector layout, selected by CalOptions.DistortionModel.ModelsToOpt:
%         'cen' 1:4   centring offsets K0, L0 (microlens array) and S0, T0 (entrance pupil)
%         'rad' 5:7   radial
%         'tan' 8:12  tangential
%         'fc'  13:15 field curvature
%         'ast' 16    astigmatism
%         'com' 17:18 coma
%         'sph' 19:20 spherical
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: D4D_UndistortRay, D4D_ApplyDistortion, D4D_CalcRayPosition, LFSetupCalModel

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer
% 2026: takes the toolbox's three hook arguments

function Ray = D4D_DistortRay( Ray, CameraModel, CalOptions )

if( isempty(CameraModel.Distortion) )
    return;
end

[K0, L0, S0, T0] = CentringTerms( CameraModel, CalOptions );

% Normalising radii at the microlens array and entrance pupil
RadiusMLA = CameraModel.NormTerm(1);
RadiusEP = CameraModel.NormTerm(2);

CurRay = D4D_CalcRayPosition( CameraModel, Ray, K0, L0, S0, T0, RadiusMLA, RadiusEP );
[RayDirection, RayPositionEP] = CurRay{1:2};
[dTheta, dGamma] = D4D_ApplyDistortion( CalOptions.DistortionModel.ModelsToOpt, CameraModel.Distortion, CurRay );

% Restore the centring offset, and the scale, of the ray positions
RayPosition = bsxfun(@plus, RayPositionEP, [S0;T0]);
RayDirection(1,:) = RayDirection(1,:) + dTheta;
RayDirection(2,:) = RayDirection(2,:) + dGamma;

Ray(1:2,:) = RayPosition .* RadiusEP;
Ray(3:4,:) = RayDirection;
end

%---------------------------------------------------------------------------------------------------
function [K0, L0, S0, T0] = CentringTerms( CameraModel, CalOptions )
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
end
