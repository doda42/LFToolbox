% LFRectCameraSetup - set up the rectified camera model, called by LFCalRectifyLF and LFCalDispRectIntrinsics
%
% Usage:
%     [RectOptions, CalInfo] = LFRectCameraSetup( LFSize, CalInfo, RectOptions )
%
% Builds the default rectified camera model with the calibration's Fn_DefaultRectCamera unless
% RectOptions.RectCameraModel is given, and applies rectification options that act through the
% calibration's camera model functions.
%
% Inputs:
%     LFSize : size of the light field to rectify
%     CalInfo : calibration, see LFUtilCalLensletCam
%     RectOptions : rectification options, see LFCalRectifyLF
%
% Outputs:
%     RectOptions : with RectCameraModel and Fn_DefaultRectCamera set
%     CalInfo : with RectOptions.NInverse_Distortion_Iters, if given, applied to its CalOptions
%
% Options from toolbox v0.5 are accepted with a warning, ID LFToolbox:MovedOption:
%     RectOptions.RectCamIntrinsicsH : used as RectOptions.RectCameraModel.EstCamIntrinsicsH
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFCalRectifyLF, LFCalDispRectIntrinsics

% Copyright (c) 2013-2020 Donald G. Dansereau
% 2026: shared by LFCalRectifyLF and LFCalDispRectIntrinsics; accepts v0.5 RectCamIntrinsicsH

function [RectOptions, CalInfo] = LFRectCameraSetup( LFSize, CalInfo, RectOptions )

RectOptions = LFDefaultField( 'RectOptions', 'Fn_DefaultRectCamera', CalInfo.CalOptions.Fn_DefaultRectCamera );

if( ~isfield( RectOptions, 'RectCameraModel' ) )
    RectCameraModel = feval( RectOptions.Fn_DefaultRectCamera, LFSize, CalInfo, RectOptions );
    if( isfield( RectOptions, 'RectCamIntrinsicsH' ) )
        warning( 'LFToolbox:MovedOption', ['RectOptions.RectCamIntrinsicsH is now ', ...
            'RectOptions.RectCameraModel.EstCamIntrinsicsH; using it'] );
        RectCameraModel.EstCamIntrinsicsH = RectOptions.RectCamIntrinsicsH;
    end
    RectOptions.RectCameraModel = RectCameraModel;
elseif( isfield( RectOptions, 'RectCamIntrinsicsH' ) )
    warning( 'LFToolbox:MovedOption', ['RectOptions.RectCamIntrinsicsH is ignored when ', ...
        'RectOptions.RectCameraModel is given; set RectCameraModel.EstCamIntrinsicsH instead'] );
end
if( isfield( RectOptions, 'RectCamIntrinsicsH' ) )
    RectOptions = rmfield( RectOptions, 'RectCamIntrinsicsH' );
end

% Iterations used to invert the distortion model, by the distortion models that iterate
if( isfield( RectOptions, 'NInverse_Distortion_Iters' ) )
    CalInfo.CalOptions.NInverse_Distortion_Iters = RectOptions.NInverse_Distortion_Iters;
end

end
