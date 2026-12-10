% LFBuildProjLensletGridModel - lenslet grid model with exit pupil estimate, for the pupil-centric model
%
% Usage:
%     LensletGridModel = LFBuildProjLensletGridModel( WhiteImage, WhiteImageMetadata, GridModelOptions )
%
% Grid fitter for the pupil-centric camera model, selected in LFUtilProcessWhiteImages with
% GridModelOptions.Fn_GridFitter = 'LFBuildProjLensletGridModel', and normally used with
% GridModelOptions.Fn_GridBuilder = 'LFBuildProjHexGrid'. Fits the grid with LFBuildLensletGridModel,
% replaces its spacing with the lenslet pitch from the metadata, keeping the grid centred, and adds
% an estimate of the main lens's exit pupil from LFFindExitPupil.
%
% Inputs:
%     WhiteImage : raw white image
%     WhiteImageMetadata : the white image's metadata
%     GridModelOptions : as for LFBuildLensletGridModel, plus
%                .XPmethod : how to find the exit pupil: 'singleGradient', 'dualGradient' or
%                            'metadata'; see LFFindExitPupil
%    .ApproxLensletSpacing : lenslet pitch in pixels, set by LFUtilProcessWhiteImages from the metadata
%
% Outputs:
%     LensletGridModel : as from LFBuildLensletGridModel, with
%         .HSpacing, .VSpacing, .HOffset, .VOffset : from the metadata's lenslet pitch
%                    .decodeSizeST : s,t samples per lenslet
%                 .XPzMeta, .Du : exit pupil and microlens array distances from the metadata, in metres
%                    .XPmethod : as given
%     .XPz, .XPgradH, .XPgradV : exit pupil estimate, see LFFindExitPupil
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFUtilProcessWhiteImages, LFBuildLensletGridModel, LFFindExitPupil, LFBuildProjHexGrid

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer; see Palmer, Griffiths, Dansereau, "Principals
% and Pupils of Lenslet-Based Light Field Camera Calibration", TPAMI 2026
% 2026: XPmethod checked; black level and Bayer order from the metadata for the exit pupil estimate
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

