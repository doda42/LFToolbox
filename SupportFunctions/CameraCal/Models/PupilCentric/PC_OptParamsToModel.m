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
% CameraModel.NormTerm, the distortion model's normalising radii, is set when distortion is
% initialised (PC_OptParamsInit) and held fixed during optimisation
end