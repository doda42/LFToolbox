% PC_OptParamsInit - set up the parameters, scaling and bounds for one pupil-centric refinement pass
%
% Usage:
%     [CalOptions, CameraModel] = PC_OptParamsInit( CameraModel, CalOptions )
%
%
% Camera model hook, set up by LFSetupCalModel and called by LFCalRefine at the start of each pass.
% The first pass (CalOptions.Iteration 1) fits without distortion; later passes add the distortion
% model, whose normalising radii CameraModel.NormTerm are fixed when distortion is first fitted.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: PC_ModelToOptParams, LFSetupCalModel, LFUtilCalLensletCam, LFCalRefine

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer
% 2026: intrinsics first, then distortion; distortion normaliser fixed when distortion is first fitted

function [CalOptions, CameraModel] = PC_OptParamsInit( CameraModel, CalOptions )

% The first pass fits the intrinsics without distortion, later passes add distortion
switch( CalOptions.Iteration )
    case 1
        CalOptions.DistortionParamsToOpt = [];
        CameraModel.Distortion = [];
    otherwise
        if( isempty( CameraModel.Distortion ) )
            CameraModel.NormTerm = DistortionNormTerm( CameraModel );
        end
        % Call the distortion model's init function
        [CameraModel, CalOptions] = feval( CalOptions.Fn_DistortInit, CameraModel, CalOptions );
end

fprintf('    Distortion: ');
disp( CalOptions.DistortionParamsToOpt );

% Import parameters for relative bounding
PP = CameraModel.PhysicalParams;
Csx = PP.Csx;
Csy = PP.Csy;

%---Scale and bounds for the optimised parameters---  % todo: make bounds and scale options
% Bounds apply to the scaled parameters; they are only set where the scale is 1 or the bound is 0
%---Setup bounds for parameter optimisation including static parameters---
%------------[Csx,      Csy,        Cux,       Cuy,       Dm,     Fm,     Du,       XPgradH,    XPgradV]
Scale =      [1,        1,          1e-2,      1e-2,      1e3,    1e3,    1e5,      1e-2,       1e-2 ];
UpperBound = [Csx + 2,  Csy + 2,    inf,       inf,       inf,    inf,    inf,      inf,        inf];
LowerBound = [Csx - 2,  Csy - 2,    -inf,      -inf,      0,        0,      0,        0,          0];

CalOptions.Bounds = [LowerBound; UpperBound];
CalOptions.OptParamsScale = Scale;

% Save the initialised camera model
CalOptions.PreviousCameraModel = CameraModel;
end

%---------------------------------------------------------------------------------------------------
% Radii that normalise ray positions in the distortion model: where the ray through the far corner
% sample, index [i,j,k,l] = LFSize, crosses the entrance pupil and the microlens array. Computed once,
% from the intrinsics when distortion is first fitted, so the distortion coefficients keep their
% meaning while the intrinsics are optimised.
function NormTerm = DistortionNormTerm( CameraModel )
[EstCamIntrinsicsH, EstInterIntrinsicsH] = PC_PhysicalParamsToIntrins( CameraModel.PhysicalParams );
LFSize = CameraModel.PhysicalParams.LFSize;
CornerIdx = [LFSize(2),LFSize(1),LFSize(4),LFSize(3),1]';
CornerEP = EstCamIntrinsicsH * CornerIdx;
CornerMLA = EstInterIntrinsicsH * CornerIdx;
radiusEP = sqrt(CornerEP(1)^2 + CornerEP(2)^2);
radiusMLA = sqrt(CornerMLA(1)^2 + CornerMLA(2)^2);
NormTerm = [radiusMLA, radiusEP];
end
