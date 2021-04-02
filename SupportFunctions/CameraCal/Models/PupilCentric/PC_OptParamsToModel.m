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
[PP.Cux,PP.Cuy,PP.Du,PP.Dm,PP.Fm,PP.XPz,PP.XPgradH,PP.XPgradV] = OptParams{:};
CameraModel.PhysicalParams = PP;
[CameraModel.EstCamIntrinsicsH,CameraModel.EstInterIntrinsicsH] = PC_PhysicalParamsToIntrins( CameraModel.PhysicalParams );

end