% LFDemoDepth - estimate disparity from light field gradients, and depth if the light field is rectified
%
% Usage:
%     LFDemoDepth
%
% Estimates the disparity of each sample, the shift in pixels between adjacent views, from the
% light field's gradients, following [1]. If the light field was rectified using a calibration, the
% disparity is also converted to metric depth using the rectified intrinsics.
%
% Run from the top level of the LFToolbox v0.5 sample pack after decoding the sample images with
% LFUtilDecodeLytroFolder. Set InputFname below to choose the light field; Images/Illum/Jacaranda
% and Images/F01/IMG_0005 work well. Thresholds are set by camera model in the settings below.
% Depth is shown only for light fields decoded with DecodeOptions.OptionalTasks = 'Rectify', which
% requires a calibration of the camera, see LFUtilCalLensletCam.
%
% [1] D. G. Dansereau and L. T. Bruton, "Gradient-based depth estimation from 4D light fields," in
% Intl. Symposium on Circuits and Systems (ISCAS), IEEE, 2004.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFUtilDecodeLytroFolder, LFCalRectifyLF, LFFiltShiftSum

% Copyright (c) 2013-2020 Donald G. Dansereau
% 2026: one demo in place of LFXSimpleDepthDemo, A and B; depth from the relative two-plane
% parameterisation

clearvars

%---Settings---
InputFname = fullfile('Images','Illum','Jacaranda__Decoded.mat');

load( InputFname, 'LF', 'LFMetadata', 'RectOptions' );

switch( LFMetadata.camera.model )
    case 'F01'
        MinGradient = 0.05;     % samples with less gradient magnitude give no estimate
        MaxAbsDisparity = 5;    % disparity is clamped to this range, pixels per view
        DepthRange = [0.14, 100];  % depths outside this range are not shown, m
    otherwise  % Illum
        MinGradient = 0.025;
        MaxAbsDisparity = 1;
        DepthRange = [0, 7];
end

%---Disparity from gradients---
LFFigure(1);
clf
subplot(221);
LFDisp( LF );
axis image
title('Input');

LFGrey = LFConvertToFloat( squeeze(LF(:,:,:,:,2)), 'double' );  % green channel only

% careful of the ordering of outputs from the gradient function
[Ls, Lt, Lv, Lu] = gradient( LFGrey );

% Along a scene point's trace, k changes by -Ls/Lu per step in i, and l by -Lt/Lv per step in j.
% The two estimates are combined weighted by gradient magnitude.
MagU = abs(Lu);
MagV = abs(Lv);
TotMag = MagU + MagV;
DispU = -Ls ./ (eps + Lu);
DispV = -Lt ./ (eps + Lv);
Disparity = (MagU.*DispU + MagV.*DispV) ./ TotMag;

% remove estimates where the gradient is weak, and clamp the rest
Disparity( TotMag < MinGradient ) = NaN;
Disparity = max( -MaxAbsDisparity, min( MaxAbsDisparity, Disparity ) );  % NaN stays NaN

subplot(222);
LFDisp( Disparity );
axis image
colorbar
title('Disparity [pixels / view]');

%---Depth, if the light field is rectified---
if( ~isfield( RectOptions, 'RectCameraModel' ) )
    fprintf('Light field is not rectified: showing disparity only. See LFCalRectifyLF for depth.\n');
    return;
end

% The rectified intrinsics H map index n = [i,j,k,l,1] to ray [s,t,u,v,1] in a relative two-plane
% parameterisation: a ray passes through s at z=0 and s+u at z=D. A point at depth z is on rays with
% s + u*z/D constant, so along its trace z = -D * ds/du. Uses i,k; assumes the same in j,l.
H = RectOptions.RectCameraModel.EstCamIntrinsicsH;
D = 1;
dsdi = H(1,1) + H(1,3) .* Disparity;
dudi = H(3,1) + H(3,3) .* Disparity;
Depth = -D .* dsdi ./ dudi;
Depth( Depth < DepthRange(1) | Depth > DepthRange(2) ) = NaN;
fprintf('Mean depth of valid estimates: %.3g m\n', mean( Depth(~isnan(Depth)) ));

subplot(224);
LFDisp( 1 ./ Depth );
axis image
colorbar
title('1 / depth [m^{-1}]');
CMap = jet;
CMap(1,:) = 0;
colormap( CMap );
