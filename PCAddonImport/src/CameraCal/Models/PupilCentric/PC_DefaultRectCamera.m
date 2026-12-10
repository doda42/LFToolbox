% todo[doc]
% PC_DefaultRectCamera - Initializes a set of intrinsics for use in rectifying light fields
% 
% Usage:
% 
%     RectCamIntrinsicsH = LFDefaultIntrinsics( LFSize, CalInfo )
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
%     RectCamIntrinsicsH : The resulting intrinsics.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFCalDispRectIntrinsics, LFRecenterIntrinsics, LFFindCalInfo, LFUtilDecodeLytroFolder

% Copyright (c) 2013-2020 Donald G. Dansereau

function DefaultRectCamera = PC_DefaultRectCamera( LFSize, CalInfo, RectOptions )

RectCamIntrinsicsH = PC_CreateSquareIntrinsic(CalInfo.CameraModel.EstCamIntrinsicsH);
RectInterIntrinsicsH = PC_CreateSquareIntrinsic(CalInfo.CameraModel.EstInterIntrinsicsH);

%---force s,t translation to CENTER---
% todo: potential bug, the RectCamIntrinsicsH is never used
RectCamIntrinsicsH = LFRecenterIntrinsics( RectCamIntrinsicsH, LFSize );
RectInterIntrinsicsH = LFRecenterIntrinsics( RectInterIntrinsicsH, LFSize );

%---Report result as a CameraModel---
DefaultRectCamera.EstCamIntrinsicsH = RectCamIntrinsicsH;
DefaultRectCamera.EstInterIntrinsicsH = RectInterIntrinsicsH;
DefaultRectCamera.Distortion = [];


