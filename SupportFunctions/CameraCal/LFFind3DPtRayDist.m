% LFFind3DPtRayDist - distances from 3D points to 3D rays
%
% Usage:
%     [Dist, ClosestPt] = LFFind3DPtRayDist( PtOnRay, RayDir, Pt3D )
%
% Used by LFCalRefine to measure the error between rays and checkerboard corners. Each column is
% one ray and one point.
%
% Inputs:
%
%     PtOnRay : 3 x N points, one on each ray
%     RayDir : 3 x N ray directions, need not be normalized
%     Pt3D : 3 x N points
%
% Outputs:
%
%     Dist : 1 x N distances from each point to its ray
%     ClosestPt : 3 x N closest point on each ray, relative to PtOnRay
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFCalRefine

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% 2026: help header

function [Dist, ClosestPt] = LFFind3DPtRayDist( PtOnRay, RayDir, Pt3D )

RayDir = RayDir ./ repmat(sqrt(sum(RayDir.^2)), 3,1); % normalize ray
Pt3D = Pt3D - PtOnRay;    % Vector to point

ClosestPt = dot(Pt3D, RayDir);
ClosestPt = repmat(ClosestPt,3,1).*RayDir; % Project point vec onto ray vec

Pt3D = Pt3D - ClosestPt;
Dist = sqrt(sum(Pt3D.^2, 1)); % Distance from point to projected point

end
