% D4D_CalcRayPosition - normalised ray positions at the entrance pupil and microlens array
%
% Usage:
%     CurRay = D4D_CalcRayPosition( CameraModel, Ray, K0, L0, S0, T0, RadiusMLA, RadiusEP )
%
% Helper for the 4D distortion model. Ray holds [s,t,u,v,1] rays at the entrance pupil; positions at
% the microlens array come from CameraModel.EstInterInvH. Positions are divided by the normalising
% radii and offset by the centring terms K0, L0 (microlens array) and S0, T0 (entrance pupil).
%
% Output CurRay is a cell array:
%     {RayDirection, RayPositionEP, RayPositionMLA, X2, Y2, x2, y2, R, r}
% with X2, Y2, R the squared coordinates and radius at the microlens array, and x2, y2, r those at the
% entrance pupil.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: D4D_DistortRay, D4D_UndistortRay, D4D_ApplyDistortion

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer

function CurRay = D4D_CalcRayPosition( CameraModel, Ray, K0, L0, S0, T0, RadiusMLA, RadiusEP )

RayDirection = Ray(3:4,:);

% Normalised position at the entrance pupil, less its centring offset
RayPositionEP = Ray(1:2,:) ./ RadiusEP;
RayPositionEP = bsxfun(@minus, RayPositionEP, [S0;T0]);

% Normalised position at the microlens array, less the offset between the optical centre and the
% centre of radial distortion
RayMLA = CameraModel.EstInterInvH * Ray;
RayPositionMLA = RayMLA(1:2,:) ./ RadiusMLA;
RayPositionMLA = bsxfun(@minus, RayPositionMLA, [K0;L0]);

X2 = RayPositionMLA(1,:).^2;
Y2 = RayPositionMLA(2,:).^2;
x2 = RayPositionEP(1,:).^2;
y2 = RayPositionEP(2,:).^2;

R = sqrt(X2 + Y2);  % radius at the microlens array (k,l)
r = sqrt(x2 + y2);  % radius at the entrance pupil (s,t)
CurRay = {RayDirection, RayPositionEP, RayPositionMLA, X2, Y2, x2, y2, R, r};
end
