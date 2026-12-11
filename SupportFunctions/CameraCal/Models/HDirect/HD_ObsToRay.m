% HD_ObsToRay - convert feature observations to rays with the HDirect camera model, as in toolbox v0.5
%
% Usage:
%     FeatObs_Ray = HD_ObsToRay( FeatObs_Idx, CameraModel, Options )
%
% Camera model hook, set up by LFSetupCalModel as CalOptions.Fn_ObsToRay. FeatObs_Idx holds
% observations as [i,j,k,l,1] column vectors; the result holds the corresponding [s,t,u,v,1] rays,
% found with CameraModel.EstCamIntrinsicsH and then distorted through Options.Fn_DistortRay.
%
% Camera model functions are named <Model>_<Step>, e.g. TL_ObsToRay for the ThinLens model and
% HD_ObsToRay for HDirect; LFSetupCalModel stores the chosen model's functions in CalOptions.Fn_*.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: HD_RayToObs, LFSetupCalModel, LFUtilCalLensletCam, LFCalRefine

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% 2026: help header

%---Convert a feature observation (pixel index) into a ray using general H and distortion---
function FeatObs_Ray = HD_ObsToRay( FeatObs_Idx, CameraModel, Options )

%---Project observed feature indices to [s,t,u,v] rays---
FeatObs_Ray = CameraModel.EstCamIntrinsicsH * FeatObs_Idx;

%---Apply distortion model---
FeatObs_Ray = feval( Options.Fn_DistortRay, FeatObs_Ray, CameraModel, Options );
