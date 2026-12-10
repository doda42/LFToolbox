% PC_OptParamsToModel - unpack optimised parameters into poses and a pupil-centric camera model
%
% Usage:
%     [EstCamPosesV, CameraModel] = PC_OptParamsToModel( Params, CalOptions, ParamsInfo )
%
%
% Camera model hook, set up by LFSetupCalModel; the inverse of PC_ModelToOptParams. Rebuilds the
% intrinsic matrices with PC_PhysicalParamsToIntrins.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: PC_ModelToOptParams, PC_PhysicalParamsToIntrins, LFSetupCalModel, LFUtilCalLensletCam, LFCalRefine

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer
% 2026: distortion normaliser no longer recomputed on every objective evaluation

function [EstCamPosesV, CameraModel] = ...
    PC_OptParamsToModel( Params, CalOptions, ParamsInfo )

P = UnflattenStruct(Params, ParamsInfo);
EstCamPosesV = P.EstCamPosesV;

CameraModel = CalOptions.PreviousCameraModel;
CameraModel.Distortion(CalOptions.DistortionParamsToOpt) = P.DistortParams;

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