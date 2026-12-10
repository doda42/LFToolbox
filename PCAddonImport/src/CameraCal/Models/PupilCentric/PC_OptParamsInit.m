%---------------------------------------------------------------------------------------------------
function [CalOptions, CameraModel] = PC_OptParamsInit( CameraModel, CalOptions )

% This model includes distortion parameters on all iterations
% Call the distortion model's init function
[CameraModel, CalOptions] = feval( CalOptions.Fn_DistortInit, CameraModel, CalOptions );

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

