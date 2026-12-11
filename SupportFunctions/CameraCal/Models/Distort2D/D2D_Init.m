% D2D_Init - set up the 2D distortion parameters for a refinement pass
%
% Usage:
%     [CameraModel, CalOptions] = D2D_Init( CameraModel, CalOptions )
%
% Distortion hook for the 2D distortion models ('2DWithBias', '2DNoBias'), set up by
% LFSetupCalModel as CalOptions.Fn_DistortInit and called by the camera model's *_OptParamsInit
% on passes that include distortion. Selects the parameters to optimize from
% CalOptions.DistortionModel.ParamsToOpt and, if the camera model has no distortion yet, starts
% them at zero.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: D2D_DistortRay, D2D_UndistortRay, LFSetupCalModel, LFCalRefine

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% 2026: help header

function [CameraModel, CalOptions] = D2D_Init( CameraModel, CalOptions )

CalOptions.DistortionParamsToOpt = CalOptions.DistortionModel.ParamsToOpt;

if( isempty(CameraModel.Distortion) && ~isempty(CalOptions.DistortionParamsToOpt) )
	CameraModel.Distortion( CalOptions.DistortionParamsToOpt ) = 0;
end

end
