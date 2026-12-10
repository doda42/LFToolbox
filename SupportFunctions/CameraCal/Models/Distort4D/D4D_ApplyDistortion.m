% D4D_ApplyDistortion - ray direction changes for the selected 4D distortion terms
%
% Usage:
%     [dTheta, dGamma] = D4D_ApplyDistortion( DistModels, DistParams, CurRay )
%
% Helper for the 4D distortion model. DistModels lists the terms in use, a subset of 'cen', 'rad',
% 'tan', 'fc', 'ast', 'com', 'sph'; DistParams is CameraModel.Distortion, laid out as listed in
% D4D_DistortRay; CurRay comes from D4D_CalcRayPosition. Returns the changes to the ray directions,
% horizontal dTheta and vertical dGamma.
%
% The astigmatism and coma terms take the field direction to be vertical, as in the published model.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: D4D_DistortRay, D4D_UndistortRay, D4D_CalcRayPosition

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer

function [dTheta,dGamma] = D4D_ApplyDistortion( DistModels, DistParams, CurRay )

[~,rayPositionEP,rayPositionMLA, ~, ~, x2, y2, R, r] = CurRay{:};
% Add radial distortion model: du/du
if( any(strcmp(DistModels, 'rad')) )
    Nu1 = DistParams(5);
    Nu2 = DistParams(6);
    Nu3 = DistParams(7);
    dTheta_radDist = rayPositionMLA(1,:) .* ((Nu1 .* R.^2) + (Nu2 .* R.^4) + (Nu3 .* R.^6));
    dGamma_radDist = rayPositionMLA(2,:) .* ((Nu1 .* R.^2) + (Nu2 .* R.^4) + (Nu3 .* R.^6));
else
    dTheta_radDist = 0;
    dGamma_radDist = 0;
end

% Add Tangential distortion model: du/du
if( any(strcmp(DistModels, 'tan')) )
    Nuv4 = DistParams(8);
    Nuv5 = DistParams(9);
    Nuv6 = DistParams(10);
    Nuv7 = DistParams(11);
    Nuv8 = DistParams(12);
    dTheta_tang = (Nuv4 .* (R.^2 + (2 .* rayPositionMLA(1,:).^2)) + (2 .* Nuv5 .* rayPositionMLA(1,:) .* rayPositionMLA(2,:))) .* (1 + Nuv6 .* R.^2 + Nuv7 .* R.^4 + Nuv8 .* R.^6);
    dGamma_tang = (Nuv5 .* (R.^2 + (2 .* rayPositionMLA(2,:).^2)) + (2 .* Nuv4 .* rayPositionMLA(1,:) .* rayPositionMLA(2,:))) .* (1 + Nuv6 .* R.^2 + Nuv7 .* R.^4 + Nuv8 .* R.^6);
else
    dTheta_tang = 0;
    dGamma_tang = 0;
end

% Add field curvature model: du/(ds * du + dv)
if( any(strcmp(DistModels, 'fc')) )
    Nuv1 = DistParams(13);
    Nuv2 = DistParams(14);
    Nuv3 = DistParams(15);
    dTheta_fCurve = rayPositionEP(1,:) .* ((Nuv1 .* R.^2) + (Nuv2 .* R.^4) + (Nuv3 .* R.^6));
    dGamma_fCurve = rayPositionEP(2,:) .* ((Nuv1 .* R.^2) + (Nuv2 .* R.^4) + (Nuv3 .* R.^6));
else
    dTheta_fCurve = 0;
    dGamma_fCurve = 0;
end

% Add Astigmatism model: du/(ds + du + dv)
if( any(strcmp(DistModels, 'ast')) )
    Ntuv1 = DistParams(16);
    dTheta_astig = 0;
    dGamma_astig = Ntuv1 .* rayPositionEP(2,:) .* R.^2;
else
    dTheta_astig = 0;
    dGamma_astig = 0;
end

% Add Coma model: du/(ds + dt + du + dv)
if( any(strcmp(DistModels, 'com')) )
    Nstuv1 = DistParams(17);
    Nstuv2 = DistParams(18);
    dTheta_coma = ((Nstuv1 .* 2 .* rayPositionEP(1,:) .* rayPositionEP(2,:)) + (4 .* Nstuv2 .* (x2 + y2) .* rayPositionEP(1,:) .* rayPositionEP(2,:))) .* R;
    dGamma_coma = ((Nstuv1 .* (x2 + (3 .* y2))) + (Nstuv2 .* (x2.^2 + (5 .* x2 .* y2) + (6 .* y2.^2)))) .* R;

else
    dTheta_coma = 0;
    dGamma_coma = 0;
end

%  Add Spherical model: du/(ds + dt)
if( any(strcmp(DistModels, 'sph')) )
    Nst2 = DistParams(19);
    Nst3 = DistParams(20);
    dTheta_sphere = rayPositionEP(1,:) .* ( Nst2 .* r.^2 + Nst3 .* r.^4);
    dGamma_sphere = rayPositionEP(2,:) .* ( Nst2 .* r.^2 + Nst3 .* r.^4);
else
    dTheta_sphere  = 0;
    dGamma_sphere = 0;
end

dTheta = dTheta_radDist + dTheta_tang + dTheta_fCurve + dTheta_astig + dTheta_coma + dTheta_sphere;
dGamma = dGamma_radDist + dGamma_tang + dGamma_fCurve + dGamma_astig + dGamma_coma + dGamma_sphere;
end
