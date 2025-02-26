function [D, lytroFL] = estimateFocalLF(LFMetadata,H)

% Calculate Fm for depth estimation, the egg unscambled by T.Coppin
% Data from Lytro
%H = RectOptions.RectCamIntrinsicsH;

Pixel = LFMetadata.devices.sensor.pixelPitch;
MLPitch = LFMetadata.devices.mla.lensPitch;
lytroFL = LFMetadata.devices.lens.focalLength;
N = 15;

Fus = 1/MLPitch;
Fua = 2/sqrt(3) * Fus;
Fs = 1/Pixel;

D = 1/-(Fua*H(3,3) - Fua*N*H(1,3) + Fs*H(1,3));
end

