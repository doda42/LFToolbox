% This function creates a 2D grid of lenslet centre locations in X,Y to use in subsequent 4D decode procedure
% INPUTS: LensletGridModel - Structure containing estimates of grid model
% parameters
% OUTPUTS: projCoords - As above but with radially projected centres for
%                       use in Pupil Centric calibration model.


function [projCoords] = LFBuildProjHexGrid( LensletGridModel)

ToOffset = eye(3);
ToOffset(1:2,3) = [LensletGridModel.HOffset, LensletGridModel.VOffset];

R = ToOffset * LFRotz(LensletGridModel.Rot);

[vv,uu] = ndgrid((0:LensletGridModel.VMax-1).*LensletGridModel.VSpacing, (0:LensletGridModel.UMax-1).*LensletGridModel.HSpacing);

uu(LensletGridModel.FirstPosShiftRow:2:end,:) = uu(LensletGridModel.FirstPosShiftRow:2:end,:) + 0.5.*LensletGridModel.HSpacing;

orthoCoords = [uu(:), vv(:), ones(numel(vv),1)];
orthoCoords = (R*orthoCoords')';
%Calculate absolute projection (px/px) from dL/dJ gradient XPgrad
% (microlens / px)
% NOTE: Check that this correct wrt decoded aspect ratio
deltaJ = 1/(LensletGridModel.XPgradV * LensletGridModel.VSpacing);
deltaI = 1/(LensletGridModel.XPgradH * LensletGridModel.HSpacing);

% Find centre of projection - assumed to be centre of sensor
GridCentre = (orthoCoords(end,:) - orthoCoords(1,:))./2;

% Apply projection to grid centres
projCoords(:,1) = orthoCoords(:,1) + (deltaI * (orthoCoords(:,1) - GridCentre(1)));
projCoords(:,2) = orthoCoords(:,2) + (deltaJ * (orthoCoords(:,2) - GridCentre(2)));

projCoords = reshape(projCoords(:,1:2), [LensletGridModel.VMax,LensletGridModel.UMax,2]);

end