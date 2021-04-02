%---------------------------------------------------------------------------------------------------
function [CalOptions, CameraModel] = PC_OptParamsInit( CameraModel, CalOptions )

% This model includes distortion parameters on all iterations
% Call the distortion model's init function
[CameraModel, CalOptions] = feval( CalOptions.Fn_DistortInit, CameraModel, CalOptions );

fprintf('    Distortion: ');
disp( CalOptions.DistortionParamsToOpt );

% Import parameters for relative bounding
PP = CameraModel.PhysicalParams;
Cux = PP.Cux;
Cuy = PP.Cuy;
Du = PP.Du;

%---
%---Setup common scale for params, helps convergence---  % todo: make param, eval built-in version
% CalOptions.OptParamsScale = [1e5,1e5,1e4,1e4,1e0,1e0,1e0,1e0,1e-6,1e-3,1e-3,1e-3,1e2,1e2]; % todo: distortion params

%---Setup bounds for parameter optimisation including static parameters---
%------------[Cux,       Cuy,       Du,         Dm,     Fm,     XPz,    XPgradH,	XPgradV]
Scale =      [1,         1,         1e-6,       1e-3,   1e-3,   1e-3,   100,        100];
UpperBound = [Cux * 1.5, Cux * 1.5, Du * 1.1,   inf,    inf,    inf,    inf,        inf];
LowerBound = [Cuy * 0.5, Cuy * 0.5, Du * 0.9,   -inf,   -inf,   -inf,   -inf,       -inf];

CalOptions.Bounds = [LowerBound; UpperBound];
% CalOptions.OptParamsScale = Scale;

CalOptions.OptParamsScale = ones(1,length(Scale));
% Save the initialised camera model
CalOptions.PreviousCameraModel = CameraModel;

