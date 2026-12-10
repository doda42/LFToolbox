% LFCutoutLensletSimple - zero the colour of samples outside each lenslet's circular aperture
%
% Usage:
%     LF = LFCutoutLensletSimple( LF, MaskRadius )
%
% Used by LFDecodeLensletImageProj. Zeroes the colour channels, 1:3, of every s,t sample farther than
% MaskRadius from the centre of the s,t plane, leaving the weight channel unchanged.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFDecodeLensletImageProj

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer
% 2026: function name matches the file; loops over k only

function LF = LFCutoutLensletSimple( LF, MaskRadius )

S0 = (size(LF,2)+1)/2;
T0 = (size(LF,1)+1)/2;
[SIdx, TIdx] = meshgrid(1:size(LF,2), 1:size(LF,1));
Mask = (TIdx - T0).^2 + (SIdx - S0).^2 <= MaskRadius.^2;

% One k at a time, to keep the temporary copy small
for( KIdx = 1:size(LF,4) )
    LF(:,:,:,KIdx,1:3) = LF(:,:,:,KIdx,1:3) .* Mask;
end
end
