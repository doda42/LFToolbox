% todo[doc]
% LFCalDispRectIntrinsics - Visualize sampling pattern resulting from a prescribed intrinsic matrix
%
% Usage: 
%     RectOptions = LFCalDispRectIntrinsics( LF, LFMetadata, RectOptions, PaintColour )
%
% During rectification, the camera model RectOptions.RectCameraModel, through its intrinsic matrix
% RectCameraModel.EstCamIntrinsicsH, determines which subset of the light field gets
% sampled into the rectified light field.  LFCalDispRectIntrinsics visualizes the resulting sampling pattern.  The
% display is interactive, generated using LFDispMousePan, and can be explored by clicking and dragging the mouse. 
% 
% If no rectified camera model is provided, a default best-guess is constructed and returned in
% RectOptions.RectCameraModel.
% 
% A typical usage pattern is to load a light field, call LFCalDispRectIntrinsics to set up the default intrinsic
% matrix, manipulate the matrix, then visualize the manipulated sampling pattern prior to employing it in one or more
% rectification calls. The function LFRecenterIntrinsics is useful in maintaining a centered sampling pattern.
% 
% This function relies on the presence of a calibration file and associated database, see LFUtilCalLensletCam and
% LFUtilDecodeLytroFolder.
% 
% Inputs:
% 
%     LF : Light field to visualize
% 
%     LFMetadata : The light field's associated metadata - needed to locate the appropriate calibration file
% 
%     [optional] RectOptions : all fields are optional, see LFCalRectifyLF for all fields
%            .RectCameraModel : The rectified camera model to visualize; the v0.5 form
%                               RectCamIntrinsicsH is accepted with a warning
% 
%     [optional] PaintColour : RGB triplet defining a base drawing colour, RGB values are in the range 0-1
%
% Outputs:
% 
%     RectOptions : RectOptions updated with any defaults that were applied
%              LF : The light field with visualized sample pattern
% 
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also:  LFCalRectifyLF, LFRecenterIntrinsics, LFUtilCalLensletCam, LFUtilDecodeLytroFolder

% Copyright (c) 2013-2020 Donald G. Dansereau
% 2026: rectified camera set up by LFRectCameraSetup; default calibration database; v0.5 options
% accepted

function [RectOptions, LF] = LFCalDispRectIntrinsics( LF, LFMetadata, RectOptions, PaintColour )

PaintColour = LFDefaultVal( 'PaintColour', [0.5,1,1] );
RectOptions = LFDefaultVal( 'RectOptions', struct );
RectOptions = LFCalDatabaseOptions( RectOptions, 'Cameras' );

RectOptions.CalibrationDatabasePath = ...
	LFLocateDatabaseFile( RectOptions.CalibrationDatabasePath, RectOptions.CalibrationDatabaseFname );

[CalInfo, RectOptions] = LFFindCalInfo( LFMetadata, RectOptions );
if( isempty( CalInfo ) )
    warning('No suitable calibration found, skipping');
    return;
end

%---Discard weight channel---
HasWeight = (size(LF,5) == 4);
if( HasWeight )
    LF = LF(:,:,:,:,1:3);
end

LFSize = size(LF);

RectOptions = LFDefaultField( 'RectOptions', 'Precision', 'single' );
[RectOptions, CalInfo] = LFRectCameraSetup( LFSize, CalInfo, RectOptions );

%--- visualize image utilization---
t_in=cast(1:LFSize(1), RectOptions.Precision);
s_in=cast(1:LFSize(2), RectOptions.Precision);
v_in=cast(1:10:LFSize(3), RectOptions.Precision);
u_in=cast(1:10:LFSize(4), RectOptions.Precision);
[tt,ss,vv,uu] = ndgrid(t_in,s_in,v_in,u_in);
InterpIdx = [ss(:)'; tt(:)'; uu(:)'; vv(:)'; ones(size(ss(:)'))];

%---Convert the index of the desired ray to a ray representation using the desired camera's model---
Ray = feval(CalInfo.CalOptions.Fn_ObsToRay, InterpIdx, RectOptions.RectCameraModel, CalInfo.CalOptions );

%---Now find the actual observation that corresponds to the desired ray---
InterpIdx = feval( CalInfo.CalOptions.Fn_RayToObs, Ray, CalInfo.CameraModel, CalInfo.CalOptions );
InterpIdx = InterpIdx(1:4,:); % drop homogeneous coordinates

InterpIdx = round(double(InterpIdx));
PaintVal = cast(double(max(LF(:))).*PaintColour, 'like', LF);
LF = 0.7*LF;

%---Clamp indices---
STUVChan = [2,1,4,3];
for( Chan=1:4 )
    InterpIdx(Chan,:) = min(LFSize(STUVChan(Chan)), max(1,InterpIdx(Chan,:)));
end

%---Paint onto LF---
RInterpIdx = sub2ind( LFSize, InterpIdx(2,:), InterpIdx(1,:), InterpIdx(4,:), InterpIdx(3,:), 1*ones(size(InterpIdx(1,:))));
LF(RInterpIdx) = PaintVal(1);
RInterpIdx = sub2ind( LFSize, InterpIdx(2,:), InterpIdx(1,:), InterpIdx(4,:), InterpIdx(3,:), 2*ones(size(InterpIdx(1,:))));
LF(RInterpIdx) = PaintVal(2);
RInterpIdx = sub2ind( LFSize, InterpIdx(2,:), InterpIdx(1,:), InterpIdx(4,:), InterpIdx(3,:), 3*ones(size(InterpIdx(1,:))));
LF(RInterpIdx) = PaintVal(3);

%---Display LF---
LFDispMousePan( LF );
