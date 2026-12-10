% PC_ObsToRay - convert feature observations to rays with the pupil-centric camera model
%
% Usage:
%     FeatObs_Ray = PC_ObsToRay( FeatObs_Idx, CameraModel, Options )
%
%
% Camera model hook, set up by LFSetupCalModel. FeatObs_Idx holds observations as [i,j,k,l,1] column
% vectors; the result holds the corresponding [s,t,u,v,1] rays, with distortion applied through
% Options.Fn_DistortRay.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: PC_RayToObs, LFSetupCalModel, LFUtilCalLensletCam, LFCalRefine

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer
% 2026: distortion hook takes the toolbox's three arguments

%---Convert a feature observation (pixel index) into a ray using general H and distortion---
function FeatObs_Ray = PC_ObsToRay( FeatObs_Idx, CameraModel, Options )

%---Project observed feature indices to [s,t,u,v] rays---
FeatObs_Ray = CameraModel.EstCamIntrinsicsH * FeatObs_Idx;
%---Apply distortion model---
FeatObs_Ray = feval( Options.Fn_DistortRay, FeatObs_Ray, CameraModel, Options );
