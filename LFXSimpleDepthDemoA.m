% LFXSimpleDepthDemoA - gradient-based slope estimation, without metric depth, Illum sample
%
% Usage:
%     LFXSimpleDepthDemoA
%
% Run from the top level of the LFToolbox v0.5 sample pack after decoding Images/Illum/Jacaranda.
% Estimates the slope of each sample; LFXSimpleDepthDemo goes on to metric depth.
%
% Based on [1] "Gradient-based Depth Estimation from 4D Light Fields" by Dansereau and Bruton, 2004.
%
% Experimental, not well tested, feedback welcome.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFXSimpleDepthDemo, LFXSimpleDepthDemoB

% Copyright (c) 2013-2020 Donald G. Dansereau

clearvars

MinGradient = 0.025;
MaxAbsSlope = 1;

load(fullfile('Images','Illum','Jacaranda__Decoded.mat'),'LF');

LFFigure(1);
subplot(211);
LFDisp(LF);
axis image
colorbar
title('In');

LF = squeeze(LF(:,:,:,:,2));  % green channel only
LF = LFConvertToFloat(LF, 'double');

[Ls,Lt,Lv,Lu] = gradient(LF);  % careful of the ordering of outputs from the gradient function

Mag1 = abs(Lu);
Mag2 = abs(Lv);
TotMag = Mag1+Mag2;

Slope1 = Ls./Lu;
Slope2 = Lt./Lv;
SlopeEst = (Mag1.*Slope1 + Mag2.*Slope2) ./ TotMag;

% threshold to remove invalid values and saturate to inrange values
SlopeEst( TotMag < MinGradient ) = NaN; 
InvalidMask = find(isnan(SlopeEst));
SlopeEst = max(-MaxAbsSlope, min(MaxAbsSlope, SlopeEst));
SlopeEst(InvalidMask) = NaN;

LFFigure(1);
subplot(212);
LFDisp(SlopeEst);
colorbar
axis image
title('Slope');
