% LFMicrolensBelonging - find the lenslet each pixel of a lenslet image belongs to
%
% Usage:
%     [Belonging, Centers] = LFMicrolensBelonging( M, N, LensletGridModel )
%
% Assigns each pixel of an M x N lenslet image to the nearest lenslet centre of the hexagonal grid
% described by LensletGridModel. Used by the decode when DecodeOptions.WeightedDemosaic or
% .WeightedInterp is true.
%
% Inputs:
%
%     M, N : size of the lenslet image in pixels
%     LensletGridModel : struct describing the lenslet grid, as built by LFBuildLensletGridModel
%
% Outputs:
%
%     Belonging : M x N index of each pixel's lenslet, into the rows of Centers
%     Centers : lenslet centres, one [x,y] row per lenslet, in pixels
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFWeightedDemosaic, LFWeightedInterp, LFDecodeLensletImageDirect

% Copyright (c) 2020 Mikael Le Pendu
%
% Quick changes to reduce memory utilisation, 2025, Donald Dansereau
% 2026: help header
% todo[refactor]: rewrite function with speed, memory efficiency in mind

function [ Belonging, Centers ] = LFMicrolensBelonging(M,N, LensletGridModel)
%LFMICROLENSBELONGING

theta = LensletGridModel.Rot;
%Horizontal and vertical spacing in the hexagonal microlens space.
Dh = LensletGridModel.HSpacing;
Dv = sqrt((Dh/2)^2 + LensletGridModel.VSpacing^2);

%Define the microlens space (conversion matrix = TI)
RRotI = [cos(theta), sin(theta); -sin(theta), cos(theta)];%counter-clockwise (for theta>0)
RHexaI = [1, -LensletGridModel.HSpacing/2/LensletGridModel.VSpacing; 0, Dv/LensletGridModel.VSpacing];%conversion from orthogonal to hexagonal (60 deg shearing of the vertical axis).
RScaleI = [1/Dh,0;0,1/Dv];%scaling so that the unit is the distance between microlens centers.
TI = RScaleI*RHexaI*RRotI;

%Inverse conversion matrices
RRot = [cos(theta), -sin(theta); sin(theta), cos(theta)];%clockwise rotation (for theta>0)
RHexa = [1, LensletGridModel.HSpacing/2/Dv; 0, LensletGridModel.VSpacing/Dv];
RScale = [Dh,0;0,Dv];
T = RRot*RHexa*RScale;

%Offset : position of the first (top left) microlens center
o = [LensletGridModel.HOffset;LensletGridModel.VOffset];
if LensletGridModel.FirstPosShiftRow == 1
   o(1) = o(1) + LensletGridModel.HSpacing/2; 
end
o = RRot * o;%Inverse rotation must be applied (the data in LensletGridModel assumes the rotation has already been corrected).

[u, v] = meshgrid(1:N, 1:M);
u = single(u(:));
v = single(v(:));
uv = [u';v'];
c = repmat(single(o),1,length(u));%offset to take the first microlens center as the origin.
kr = single(TI*(uv - c));

clear u
clear v
clear o

%Find 4 closest centers in hexagonal space by rounding (integer position in
%this space are microlens centers). One of them is the closest in the sensor space.
k = zeros(size(kr,1), size(kr,2), 4, 'single');
k(:,:,1) = [floor(kr(1,:));floor(kr(2,:))];
k(:,:,2) = [ceil(kr(1,:));floor(kr(2,:))];
k(:,:,3) = [floor(kr(1,:));ceil(kr(2,:))];
k(:,:,4) = [ceil(kr(1,:));ceil(kr(2,:))];

krsize = size(kr);
clear kr

%Convert centers positions back to sensor space.
X = zeros(krsize(1), krsize(2), 4, 'single');
X(:,:,1) = T*k(:,:,1) + c;
X(:,:,2) = T*k(:,:,2) + c;
X(:,:,3) = T*k(:,:,3) + c;
X(:,:,4) = T*k(:,:,4) + c;

clear c
clear k

%Find the closest among the 4 in sensor space.
radius2 = (X(1,:,:) - repmat(uv(1,:),1,1,4)).^2 + (X(2,:,:) - repmat(uv(2,:),1,1,4)).^2;
clear uv

[~, idx] = min(radius2,[],3);
clear radius2

Xf = zeros(krsize, 'single');
for i = 1:4
   Xf(:,idx == i) = X(:,idx == i,i);
end
clear X

[Centers, ~, idx] = unique(Xf','rows');
Belonging = reshape(idx, M,N);

end

