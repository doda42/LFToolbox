% LFTestCalKeyNumbers - The calibration quantities to compare across versions
%
% Usage:
%   K = LFTestCalKeyNumbers( CalInfo )
%
% Collects RMSE, SSE, poses, intrinsics and distortion from a calibration, wherever each toolbox
% version stores them.
%
% See also: LFTestGroupCalibration, LFTestGroupPaperCal

% Copyright (c) 2026 Donald G. Dansereau

function K = LFTestCalKeyNumbers( CalInfo )
K = struct;
if( isfield( CalInfo, 'ReprojectionError' ) )
    K.RMSE = CalInfo.ReprojectionError.RMSE;
    K.SSE = CalInfo.ReprojectionError.SSE;
end
if( isfield( CalInfo, 'EstCamPosesV' ) )
    K.EstCamPosesV = CalInfo.EstCamPosesV;
    K.NumPoses = size( CalInfo.EstCamPosesV, 1 );
end
Model = CalInfo;
if( isfield( CalInfo, 'CameraModel' ) )
    Model = CalInfo.CameraModel;
end
if( isfield( Model, 'EstCamIntrinsicsH' ) )
    K.EstCamIntrinsicsH = Model.EstCamIntrinsicsH;
end
if( isfield( Model, 'EstCamDistortionV' ) )
    K.EstCamDistortionV = Model.EstCamDistortionV;
end
if( isfield( Model, 'Distortion' ) )
    K.Distortion = Model.Distortion;   % v0.6 modular models
end
end

