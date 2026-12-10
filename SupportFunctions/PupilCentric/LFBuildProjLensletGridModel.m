% LFBuildProjLensletGridModel - builds a projected lenslet grid model from a white image, called by LFUtilProcessWhiteImages
%
% Usage:
%     LensletGridModel = LFBuildProjLensletGridModel( WhiteImg, todo[doc], GridModelOptions, DebugDisplay )
%
% Inputs: 
%             WhiteImg : path of an image taken through a diffuser, or of an entirely white scene
% 
%     GridModelOptions : struct controlling the model-bulding options
%
%                       .XPmethod : Method for determining the location of
%                                   exit pupil for projected lenslet grids.
%                                   Options: 'singleGradient', 'metadata'
%                 
%           .ApproxLensletSpacing : A rough initial estimate to initialize the lenslet spacing
%                                   computation
%           .FilterDiskRadiusMult : Filter disk radius for prefiltering white image for locating
%                                   lenslets; expressed relative to lenslet spacing; e.g. a
%                                   value of 1/3 means a disk filter with a radius of 1/3 the
%                                   lenslet spacing
%                        .CropAmt : Defines a region of interest: CropAmt determines image edge 
%                                   pixels to ignore when finding the grid; works with CropOffset;
%                                   default 0; a 1D entry gets repeated to apply to horizontal and
%                                   vertical directions
%                     .CropOffset : Defines a decentering for the region of interest; default 0; a
%                                   1D entry gets repeated to apply to horizontal and vertical
%                                   directions
%                       .SkipStep : As a speed optimization, not all lenslet centers contribute
%                                   to the grid estimate; <SkipStep> pixels are skipped between
%                                   lenslet centers that get used; a value of 1 means use all
%           [optional] .Precision : 'single' or 'double'
% 
%  [optional] DebugDisplay : enables a debugging display, default false
% 
% Outputs:
% 
%     LensletGridModel : struct describing the lenslet grid
%         .HSpacing, .VSpacing : Spacing between lenslets, in pixels
%          .HOffset, .VOffset  : Offset of first lenslet, in pixels
%                         .Rot : Rotation of lenslets, in radians       
%                         .XPz : Estimate of exit pupil location, in metres
%           .XPgradH, .XPgradV : Estimate of exit pupil epipolar gradient,
%                                unitless
% 
%     GridCoords : a list of N x M x 2 pixel coordinates generated from the estimated
%                  LensletGridModel, where N and M are the estimated number of lenslets in the
%                  horizontal and vertical directions, respectively.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also:  LFUtilProcessWhiteImages

% Copyright (c) 2013-2020 Donald G. Dansereau

% D.Palmer added to codebase 2025. For details refer: 'Principals and Pupils of ...
% Lenslet-Based Light Field Camera Calibration'
function LensletGridModel = LFBuildProjLensletGridModel( WhiteImage, WhiteImageMetadata, GridModelOptions )

ValidXPmethods = {'singleGradient', 'dualGradient', 'metadata'};
if( ~isfield( GridModelOptions, 'XPmethod' ) || ~any( strcmp( GridModelOptions.XPmethod, ValidXPmethods ) ) )
	error( 'LFBuildProjLensletGridModel: GridModelOptions.XPmethod must be one of: %s', strjoin( ValidXPmethods, ', ' ) );
end

%---Sensor black level and Bayer order, for decoding the white image when finding the exit pupil---
BlackLevel = WhiteImageMetadata.image.rawDetails.pixelFormat.black.gr;
switch( WhiteImageMetadata.camera.model )
	case 'F01'
		DemosaicOrder = 'bggr';
	case 'B01'
		DemosaicOrder = 'grbg';
	otherwise
		error( 'LFBuildProjLensletGridModel: unrecognised camera model %s', WhiteImageMetadata.camera.model );
end
%---Initialise using non-projected centre distance from metadata
LensletGridModel = LFBuildLensletGridModel( WhiteImage, WhiteImageMetadata, GridModelOptions );
 
MetaHSpacing = GridModelOptions.ApproxLensletSpacing;
MetaVSpacing = MetaHSpacing * sqrt(3)/2;
% Recompute lenslet spacing and offsets using metadata lenslet size
MetaHOffset = LensletGridModel.HOffset + (LensletGridModel.UMax * (LensletGridModel.HSpacing - MetaHSpacing)/2);
MetaVOffset = LensletGridModel.VOffset + (LensletGridModel.VMax * (LensletGridModel.VSpacing - MetaVSpacing)/2);

LensletGridModel.HOffset = MetaHOffset;
LensletGridModel.VOffset = MetaVOffset;
LensletGridModel.HSpacing = MetaHSpacing;
LensletGridModel.VSpacing = MetaVSpacing;

LensletGridModel.decodeSizeST = floor(LensletGridModel.HSpacing) + 1;

GridCoords = LFBuildHexGrid( LensletGridModel );

%---Find exit pupil depth and gradient information from metadata and white image---
% Exit Pupil offset metadata used for comparison with XPmethod == 'metadata'
LensletGridModel.XPzMeta = WhiteImageMetadata.devices.lens.exitPupilOffset.z;
LensletGridModel.Du = WhiteImageMetadata.devices.mla.sensorOffset.z;
LensletGridModel.XPmethod = GridModelOptions.XPmethod;
% Find exit pupil gradient
LensletGridModel = LFFindExitPupil( WhiteImage, GridCoords, LensletGridModel, BlackLevel, DemosaicOrder );
end

