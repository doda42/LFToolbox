%---------------------------------------------------------------------------------------------------
function [EstCamPosesV, CameraModel] = ...
	PC_OptParamsToModel( Params, CalOptions, ParamsInfo )

P = UnflattenStruct(Params, ParamsInfo);
EstCamPosesV = P.EstCamPosesV;

CameraModel = CalOptions.PreviousCameraModel;
CameraModel.Distortion(CalOptions.DistortionParamsToOpt) = P.DistortParams;

% DEV NOTE: Matlab implementation of LM allows for expected scaling values
OptParams = P.PtoOpt ./ CalOptions.OptParamsScale;  % bring values to similar scale
OptParams = num2cell(OptParams);

PP = CameraModel.PhysicalParams;
[PP.Csx, PP.Csy,PP.Cux,PP.Cuy,PP.Dm,PP.Fm, PP.Du, PP.XPgradH, PP.XPgradV] = OptParams{:};
CameraModel.PhysicalParams = PP;
[CameraModel.EstCamIntrinsicsH,CameraModel.EstInterIntrinsicsH, CameraModel.EstInterInvH]...
    = PC_PhysicalParamsToIntrins( CameraModel.PhysicalParams );
% Calculate Noralisation terms
% Find maximum size of pupil and MLA
LFSize = CameraModel.PhysicalParams.LFSize;
MaxSizeEP = CameraModel.EstCamIntrinsicsH * [LFSize(2),LFSize(1),LFSize(4),LFSize(3),1]';
radiusEP = sqrt(MaxSizeEP(1)^2 +MaxSizeEP(2)^2);
MaxSizeMLA = CameraModel.EstInterIntrinsicsH * [1,1,1,1,1]';
radiusMLA = sqrt(MaxSizeMLA(1)^2 +MaxSizeMLA(2)^2);
CameraModel.NormTerm = [radiusMLA,radiusEP];
end