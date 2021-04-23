% todo[doc]
function LensletGridModel = LFBuildProjLensletGridModel( WhiteImage, WhiteImageMetadata, GridModelOptions )

%---Start with built-in grid finder---
LensletGridModel = LFBuildLensletGridModel( WhiteImage, WhiteImageMetadata, GridModelOptions );
GridCoords = LFBuildHexGrid( LensletGridModel );

%---Find exit pupil depth and gradient information from metadata and white image---
LensletGridModel.XPzMeta = WhiteImageMetadata.devices.lens.exitPupilOffset.z;
LensletGridModel = LFFindExitPupil( WhiteImage, GridCoords, LensletGridModel );

