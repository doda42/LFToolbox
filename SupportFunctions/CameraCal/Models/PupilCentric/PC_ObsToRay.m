% todo[doc]
% todo[doc] : naming convention for camera models
% note: accepts many feature observations packed as column vectors

%---Convert a feature observation (pixel index) into a ray using general H and distortion---
function FeatObs_Ray = PC_ObsToRay( FeatObs_Idx, CameraModel, Options )

%---Project observed feature indices to [s,t,u,v] rays---
FeatObs_Ray = CameraModel.EstCamIntrinsicsH * FeatObs_Idx;
FeatObs_InterRay = CameraModel.EstInterIntrinsicsH * FeatObs_Idx;
LFSize = CameraModel.PhysicalParams.LFSize;
% Find maximum size of pupil and MLA
MaxSizeEP = CameraModel.EstCamIntrinsicsH * [LFSize(2),LFSize(1),LFSize(4),LFSize(3),1]';
MaxSizeMLA = CameraModel.EstInterIntrinsicsH * [1,1,1,1,1]';
% TODO: Check method, if large offset exists, this produces
% potential error. Also,it may change every iteration
CameraModel.NormTerm = abs([MaxSizeEP(1),MaxSizeEP(2),MaxSizeMLA(1),MaxSizeMLA(2)]);

%---Apply distortion model---
FeatObs_Ray = feval( Options.Fn_DistortRay, FeatObs_Ray, FeatObs_InterRay, CameraModel, Options );
