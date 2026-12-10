% LFMapRectifiedToMeasured - map sample indices in a rectified light field to the measured light field
%
% Usage:
%     MeasuredIdx = LFMapRectifiedToMeasured( RectIdx, CalInfo, RectOptions )
%     MeasuredIdx = LFMapRectifiedToMeasured( RectIdx, CalInfo, RectOptions, LFSize )
%
% Finds, for each sample of a rectified light field, where it was measured in the unrectified light
% field, following the calibrated camera model including its distortion. This is the mapping
% LFCalRectifyLF uses to resample the light field. It is useful for example to find which measured
% samples, and so which lenslets and pixels, a rectified view draws on.
%
% Indices follow the intrinsic matrices: [i,j,k,l] indexes the light field as LF(j,i,l,k,:), i.e.
% i,k are horizontal and j,l vertical. Measured indices are continuous: rectification interpolates
% between the nearest measured samples.
%
% Inputs:
%     RectIdx : rectified sample indices, 4xN [i;j;k;l] or 5xN homogeneous [i;j;k;l;1]
%     CalInfo : calibration, e.g. from LFFindCalInfo, see LFUtilCalLensletCam
%     RectOptions : rectification options, see LFCalRectifyLF. Those saved with a rectified light
%                   field hold its rectified camera model, RectOptions.RectCameraModel
%     [optional] LFSize : size of the light field; needed only if RectOptions has no
%                         RectCameraModel, to build the default one
%
% Outputs:
%     MeasuredIdx : 4xN continuous indices [i;j;k;l] into the measured light field
%
% Example:
%     % where the central view of a rectified light field was measured
%     load( 'Images/F01/IMG_0002__Decoded.mat', 'LF', 'LFMetadata', 'RectOptions' );
%     CalInfo = LFFindCalInfo( LFMetadata, RectOptions );
%     LFSize = size( LF );
%     [kk, ll] = ndgrid( 1:LFSize(4), 1:LFSize(3) );
%     c = ceil( LFSize(1:2) / 2 );
%     RectIdx = [c(2)*ones(1,numel(kk)); c(1)*ones(1,numel(kk)); kk(:)'; ll(:)'];
%     MeasuredIdx = LFMapRectifiedToMeasured( RectIdx, CalInfo, RectOptions );
%
% Options from toolbox v0.5 in RectOptions are accepted, see LFRectCameraSetup.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFCalRectifyLF, LFCalDispRectIntrinsics, LFFindCalInfo, LFUtilDecodeLytroFolder

% Copyright (c) 2013-2020 Donald G. Dansereau
% 2026: works through the calibration's camera model functions, so with any camera model; public

function MeasuredIdx = LFMapRectifiedToMeasured( RectIdx, CalInfo, RectOptions, LFSize )

LFSize = LFDefaultVal( 'LFSize', [] );
if( ~isfield( RectOptions, 'RectCameraModel' ) && isempty( LFSize ) )
    error( 'LFToolbox:Input', ['RectOptions has no RectCameraModel: pass LFSize to build the ', ...
        'default one'] );
end
[RectOptions, CalInfo] = LFRectCameraSetup( LFSize, CalInfo, RectOptions );

if( size( RectIdx, 1 ) == 4 )
    RectIdx(5,:) = 1;
end

% The rectified sample's ray, from the rectified camera model, then where the calibrated camera
% measured that ray
Ray = feval( CalInfo.CalOptions.Fn_ObsToRay, RectIdx, RectOptions.RectCameraModel, CalInfo.CalOptions );
MeasuredIdx = feval( CalInfo.CalOptions.Fn_RayToObs, Ray, CalInfo.CameraModel, CalInfo.CalOptions );
MeasuredIdx = MeasuredIdx(1:4,:); % drop homogeneous coordinates

end
