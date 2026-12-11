% LFBuildHexGrid - lenslet centre positions from a lenslet grid model
%
% Usage:
%     GridCoords = LFBuildHexGrid( LensletGridModel )
%
% Builds the hexagonal grid of lenslet centres described by LensletGridModel: VMax rows of UMax
% lenslets at the given spacing, with every second row, starting at FirstPosShiftRow, shifted by
% half a lenslet, then rotated by Rot and offset by HOffset, VOffset. This is the default grid
% builder for white image processing and decoding, GridModelOptions.Fn_GridBuilder.
%
% Inputs:
%
%     LensletGridModel : struct describing the lenslet grid, as built by LFBuildLensletGridModel,
%                        with fields .HSpacing, .VSpacing, .HOffset, .VOffset, .Rot, .UMax, .VMax
%                        and .FirstPosShiftRow
%
% Outputs:
%
%     GridCoords : VMax x UMax x 2 lenslet centre positions in pixels, [x,y] in the last dimension
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFBuildLensletGridModel, LFBuildProjHexGrid, LFUtilProcessWhiteImages

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% 2026: help header

function [GridCoords] = LFBuildHexGrid( LensletGridModel )

ToOffset = eye(3);
ToOffset(1:2,3) = [LensletGridModel.HOffset, LensletGridModel.VOffset];

R = ToOffset * LFRotz(LensletGridModel.Rot);

[vv,uu] = ndgrid((0:LensletGridModel.VMax-1).*LensletGridModel.VSpacing, (0:LensletGridModel.UMax-1).*LensletGridModel.HSpacing);

uu(LensletGridModel.FirstPosShiftRow:2:end,:) = uu(LensletGridModel.FirstPosShiftRow:2:end,:) + 0.5.*LensletGridModel.HSpacing;

GridCoords = [uu(:), vv(:), ones(numel(vv),1)];
GridCoords = (R*GridCoords')';

GridCoords = reshape(GridCoords(:,1:2), [LensletGridModel.VMax,LensletGridModel.UMax,2]);

end
