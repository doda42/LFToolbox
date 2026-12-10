% PC_RayToObs - convert rays to feature observations with the pupil-centric camera model
%
% Usage:
%     FeatObs_Idx = PC_RayToObs( FeatObs_Ray, CameraModel, Options )
%
%
% Camera model hook, set up by LFSetupCalModel; the inverse of PC_ObsToRay. Distortion is removed
% through Options.Fn_UndistortRay.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: PC_ObsToRay, LFSetupCalModel, LFUtilCalLensletCam, LFCalRefine

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer

%---Convert a ray to its corresponding feature observation (pixel index) using general H and distortion---
function FeatObs_Idx = PC_RayToObs( FeatObs_Ray, CameraModel, Options )

%---Apply inverse lens distortion to yield the undistorted ray---
FeatObs_Ray = feval( Options.Fn_UndistortRay, FeatObs_Ray, CameraModel, Options );

%---Convert the undistorted ray to the corresponding index using the calibrated intrinsics---
FeatObs_Idx = CameraModel.EstCamIntrinsicsH^-1 * FeatObs_Ray;
