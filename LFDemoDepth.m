% LFDemoDepth - estimate disparity from light field gradients, and depth if the light field is rectified
%
% Usage:
%     LFDemoDepth
%
% Estimates the disparity of each sample, the shift in pixels between adjacent views, from the
% light field's gradients, following [1]. Disparity needs no calibration, and without one it is the
% best available: it varies monotonically with depth, but how it maps to metres depends on the
% camera. If the light field was rectified using a calibration, the disparity is also converted to
% metric depth using the rectified intrinsics.
%
% Run from the top level of the LFToolbox v0.5 sample pack after LFDemoQuickTour, which decodes and
% rectifies the sample images. The default input, Images/F01/IMG_0005, is rectified using the
% sample pack's calibration, so both disparity and depth are shown. The Illum images have no
% calibration in the sample pack; set InputFname to Images/Illum/Jacaranda__Decoded.mat to see
% disparity alone. Thresholds are set by camera model in the settings below. To calibrate your own
% camera see LFUtilCalLensletCam.
%
% [1] D. G. Dansereau and L. T. Bruton, "Gradient-based depth estimation from 4D light fields," in
% Intl. Symposium on Circuits and Systems (ISCAS), IEEE, 2004.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFDemoQuickTour, LFUtilDecodeLytroFolder, LFCalRectifyLF, LFFiltShiftSum

% Copyright (c) 2013-2020 Donald G. Dansereau
% 2026: one demo in place of LFXSimpleDepthDemo, A and B; depth from the relative two-plane
% parameterisation

clearvars

%---Settings---
InputFname = fullfile('Images','F01','IMG_0005__Decoded.mat');
% InputFname = fullfile('Images','Illum','Jacaranda__Decoded.mat');  % not calibrated: disparity only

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

% clamp, then remove estimates where the gradient is weak; in this order because min and max
% ignore NaN
Disparity = max( -MaxAbsDisparity, min( MaxAbsDisparity, Disparity ) );
Disparity( TotMag < MinGradient ) = NaN;

subplot(222);
LFDisp( Disparity );
axis image
colorbar
title('Disparity [pixels / view]');

%---Depth, if the light field is rectified---
if( ~isfield( RectOptions, 'RectCameraModel' ) )
    fprintf(['Light field is not rectified, so disparity is the best estimate available. Depth in\n', ...
        'metres needs a calibration, see LFUtilCalLensletCam and LFCalRectifyLF.\n']);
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
