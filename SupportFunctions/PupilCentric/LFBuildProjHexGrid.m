% LFBuildProjHexGrid - lenslet centres projected from the exit pupil, for the pupil-centric model
%
% Usage:
%     GridCoords = LFBuildProjHexGrid( LensletGridModel )
%
% Grid builder for white image processing and decoding with the pupil-centric model, selected with
% GridModelOptions.Fn_GridBuilder = 'LFBuildProjHexGrid'. Builds the hexagonal grid of lenslet
% centres as LFBuildHexGrid does, then scales it about the grid's centre by the exit pupil gradients
% LensletGridModel.XPgradH and .XPgradV: each lenslet image is centred where the line from the exit
% pupil through the lenslet meets the sensor.
%
% Output GridCoords is VMax x UMax x 2, as for LFBuildHexGrid.
%
% The projection centre is taken as half the grid's extent, an approximation to the principal point;
% the resulting offset is of order 1e-3 pixels.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFBuildHexGrid, LFBuildProjLensletGridModel, LFDecodeLensletImageProj

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer
% 2026: builds on LFBuildHexGrid rather than copying it

function GridCoords = LFBuildProjHexGrid( LensletGridModel )

OrthoCoords = LFBuildHexGrid( LensletGridModel );
OrthoCoords = reshape( OrthoCoords, [], 2 );

% Projection per pixel, from the exit pupil gradients in lenslets per pixel
DeltaJ = 1/(LensletGridModel.XPgradV * LensletGridModel.VSpacing);
DeltaI = 1/(LensletGridModel.XPgradH * LensletGridModel.HSpacing);

GridCentre = (OrthoCoords(end,:) - OrthoCoords(1,:))./2;

ProjCoords(:,1) = OrthoCoords(:,1) + (DeltaI * (OrthoCoords(:,1) - GridCentre(1)));
ProjCoords(:,2) = OrthoCoords(:,2) + (DeltaJ * (OrthoCoords(:,2) - GridCentre(2)));

GridCoords = reshape( ProjCoords, [LensletGridModel.VMax, LensletGridModel.UMax, 2] );
end
