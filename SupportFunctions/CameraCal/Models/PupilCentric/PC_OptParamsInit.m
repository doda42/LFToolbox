%---------------------------------------------------------------------------------------------------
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
Cux = PP.Cux;
Cuy = PP.Cuy;
Du = PP.Du;

%---
%---Setup common scale for params, helps convergence---  % todo: make param, eval built-in version
% CalOptions.OptParamsScale = [1e5,1e5,1e4,1e4,1e0,1e0,1e0,1e0,1e-6,1e-3,1e-3,1e-3,1e2,1e2]; % todo: distortion params

%---Setup bounds for parameter optimisation including static parameters---
%------------[Csx,      Csy,        Cux,       Cuy,       Dm,     Fm,     Du,       XPgradH,    XPgradV]
Scale =      [1,        1,          1e-2,      1e-2,      1e3,    1e3,    1e5,      1e-2,       1e-2 ];
UpperBound = [Csx + 2,  Csy + 2,    inf,       inf,       inf,    inf,    inf,      inf,        inf];
LowerBound = [Csx - 2,  Csy - 2,    -inf,      -inf,      0,        0,      0,        0,          0];

CalOptions.Bounds = [LowerBound; UpperBound];
CalOptions.OptParamsScale = Scale;

% CalOptions.OptParamsScale = ones(1,length(Scale));
% Save the initialised camera model
CalOptions.PreviousCameraModel = CameraModel;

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
