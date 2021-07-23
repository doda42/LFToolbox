% todo[doc]
function LensletGridModel = LFBuildProjLensletGridModel( WhiteImage, WhiteImageMetadata, GridModelOptions )
%---Start with built-in grid finder---
LensletGridModel = LFBuildLensletGridModel( WhiteImage, WhiteImageMetadata, GridModelOptions );
%---Initialise using non-projected centre distance from metadata
%todo: future work to include general method for identifying non-projectedt
%lenslet spacing

% Recompute lenslet spacing and offsets using metadata lenslet size 
MetaHSpacing = GridModelOptions.ApproxLensletSpacing;
MetaVSpacing = MetaHSpacing * sqrt(3)/2;

MetaHOffset = LensletGridModel.HOffset + (LensletGridModel.UMax * (LensletGridModel.HSpacing - MetaHSpacing)/2);
MetaVOffset = LensletGridModel.VOffset + (LensletGridModel.VMax * (LensletGridModel.VSpacing - MetaVSpacing)/2);

LensletGridModel.HOffset = MetaHOffset;
LensletGridModel.VOffset = MetaVOffset;
LensletGridModel.HSpacing = MetaHSpacing;
LensletGridModel.VSpacing = MetaVSpacing;

LensletGridModel.decodeSizeST = floor(LensletGridModel.HSpacing) + 1;

GridCoords = LFBuildHexGrid( LensletGridModel );

%---Find exit pupil depth and gradient information from metadata and white image---
LensletGridModel.XPzMeta = WhiteImageMetadata.devices.lens.exitPupilOffset.z
LensletGridModel.Du = WhiteImageMetadata.devices.mla.sensorOffset.z
% NOTE: remove following code
useMetadata = 1;
if useMetadata
    LensletGridModel.XPgradH = LensletGridModel.XPzMeta/(LensletGridModel.HSpacing * LensletGridModel.Du);
    LensletGridModel.XPgradV = LensletGridModel.XPzMeta/(LensletGridModel.VSpacing * LensletGridModel.Du);
else
    LensletGridModel = LFFindExitPupil( WhiteImage, GridCoords, LensletGridModel );
end

