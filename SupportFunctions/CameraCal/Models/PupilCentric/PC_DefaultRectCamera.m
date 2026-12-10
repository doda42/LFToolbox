% PC_DefaultRectCamera - default rectified camera for the pupil-centric camera model
%
% Usage:
%
%     DefaultRectCamera = PC_DefaultRectCamera( LFSize, CalInfo, RectOptions )
%
% This gets called by LFCalDispRectIntrinsics to set up a default set of intrinsics for rectification. Based on the
% calibration information and the dimensions of the light field, a set of intrinsics is selected which yields square
% pixels in ST and UV. Ideally the values will use the hypercube-shaped light field space efficiently, leaving few black
% pixels at the edges, and bumping as little information /outside/ the hypercube as possible.
%
% The sampling pattern yielded by the resulting intrinsics can be visualized using LFCalDispRectIntrinsics.
%
% Inputs :
%
%     LFSize : Size of the light field to rectify
%
%     CalInfo : Calibration info as loaded by LFFindCalInfo, for example.
%
% Outputs:
%
%     DefaultRectCamera : a CameraModel with the resulting EstCamIntrinsicsH and no distortion.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: TL_DefaultRectCamera, LFCalDispRectIntrinsics, LFRecenterIntrinsics, LFFindCalInfo, LFUtilDecodeLytroFolder

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer
% 2026: same rectified camera as the thin lens model; the unused second matrix is gone

function DefaultRectCamera = PC_DefaultRectCamera( LFSize, CalInfo, RectOptions )

% The rectified camera has no distortion, so PC_ObsToRay needs only its EstCamIntrinsicsH: the
% same square, centred intrinsics as for the thin lens model
DefaultRectCamera = TL_DefaultRectCamera( LFSize, CalInfo, RectOptions );
end
