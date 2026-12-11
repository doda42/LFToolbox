% HD_RayToObs - convert rays to feature observations with the HDirect camera model, as in toolbox v0.5
%
% Usage:
%     FeatObs_Idx = HD_RayToObs( FeatObs_Ray, CameraModel, Options )
%
% Camera model hook, set up by LFSetupCalModel as CalOptions.Fn_RayToObs; the inverse of
% HD_ObsToRay. Distortion is removed through Options.Fn_UndistortRay, then the rays are mapped
% to [i,j,k,l,1] indices with the inverse of CameraModel.EstCamIntrinsicsH.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: HD_ObsToRay, LFSetupCalModel, LFCalRectifyLF, LFMapRectifiedToMeasured

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% 2026: help header

%---Convert a ray to its corresponding feature observation (pixel index) using general H and distortion---
function FeatObs_Idx = HD_RayToObs( FeatObs_Ray, CameraModel, Options )

%---Apply inverse lens distortion to yield the undistorted ray---
FeatObs_Ray = feval( Options.Fn_UndistortRay, FeatObs_Ray, CameraModel, Options );

%---Convert the undistorted ray to the corresponding index using the calibrated intrinsics---
FeatObs_Idx = CameraModel.EstCamIntrinsicsH^-1 * FeatObs_Ray;