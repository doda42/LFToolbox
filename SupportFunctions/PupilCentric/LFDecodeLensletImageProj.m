% LFDecodeLensletImageProj - decode a lenslet image on the projected lenslet grid, for the pupil-centric model
%
% Usage:
%     [LF, LFWeight, DecodeOptions, LFRaw] = LFDecodeLensletImageProj( LensletImage, WhiteImg, LensletGridModel, DecodeOptions )
%
% Decoder for the pupil-centric camera model, selected with DecodeOptions.Fn_Decode =
% 'LFDecodeLensletImageProj' and called by LFLytroDecodeImage in place of LFDecodeLensletImageDirect.
% Lenslet centres come from LFBuildProjHexGrid, so the white images must have been processed with
% LFBuildProjLensletGridModel. The lenslet image is devignetted by dividing by the white image,
% demosaiced, sampled around each projected lenslet centre, and dehexed by shifting alternate rows.
% No colour correction is applied.
%
% Inputs:
%     LensletImage, WhiteImg : raw lenslet and white images
%     LensletGridModel : as built by LFBuildProjLensletGridModel
%     DecodeOptions :
%         .DemosaicOrder : Bayer order, set by LFLytroDecodeImage
%         .LevelLimits : sensor black and white levels, set by LFLytroDecodeImage from the metadata
%         .DehexMethod : 'compact', the only option
%
% Outputs:
%     LF : decoded light field, colour channels
%     LFWeight : weight channel, from the white image
%     DecodeOptions : as applied
%     LFRaw : the devignetted, demosaiced lenslet image
%
% todo: the lenslet projection could become an option of LFDecodeLensletImageDirect, to share its
% colour handling and resampling
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFLytroDecodeImage, LFDecodeLensletImageDirect, LFBuildProjHexGrid, LFBuildProjLensletGridModel

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer
% 2026: black level from the metadata; 'lossless' dehex removed

function [LF, LFWeight, DecodeOptions, LFRaw] = LFDecodeLensletImageProj( LensletImage, WhiteImg, LensletGridModel, DecodeOptions )

%---Tweakables---
DecodeOptions = LFDefaultField( 'DecodeOptions', 'DehexMethod', 'compact' ); % only 'compact' is supported
% LevelLimits come from the light field's metadata via LFLytroDecodeImage; this default is a failsafe, as in LFDecodeLensletImageDirect
DecodeOptions = LFDefaultField( 'DecodeOptions', 'LevelLimits', [min(WhiteImg(:)), max(WhiteImg(:))] );
% todo[refactor]: accept a Precision parameter, 'single' or 'double'


IJradius = floor(LensletGridModel.decodeSizeST/2);
IVec = -IJradius:IJradius;
JVec = IVec;

%---Devignette image---

fprintf('Devignetting... ');
BlackLevel = DecodeOptions.LevelLimits(1);  % sensor black level, from the light field's metadata
WhiteImg = WhiteImg - BlackLevel;
WhiteImg = LFConvertToFloat(WhiteImg);
LFRaw = LensletImage;
LFRaw = LFRaw - BlackLevel;
LFRaw = LFConvertToFloat(LFRaw);
LFRaw = LFRaw ./ WhiteImg;
LFRaw = round(LFRaw * 2^16);
LFRaw = cast(LFRaw,'uint16');

%---Demosaic image---
LFRaw = demosaic(LFRaw, DecodeOptions.DemosaicOrder);
LFRaw = LFConvertToFloat(LFRaw);
LFRaw = LFRaw ./ max(LFRaw(:));

LFRaw(:,:,4) = WhiteImg;
DecodeOptions.NColChans = 3;

%---Projected lenslet grid---
fprintf('\nFinding new grid....');

% Lenslet centres projected from the exit pupil
[GridCoords] = LFBuildProjHexGrid( LensletGridModel);


%---Decode image---
%---interp by shifting around individual lenslet images---
KVec = 1:LensletGridModel.UMax;
LVec = 1:LensletGridModel.VMax;

LFSize = [length(JVec),length(IVec),length(LVec),length(KVec),4];
LF = zeros(LFSize,'single');

Interpolant = griddedInterpolant( LFRaw(:,:,:) );
Interpolant.Method = 'linear';
Interpolant.ExtrapolationMethod = 'nearest';


fprintf('\nDecoding to 4D...');
DecodeTime = tic;
for( KIdx = 1:length(KVec) )
    Kgoal = KVec(KIdx);
    for( LIdx = 1:length(LVec) )
        Lgoal = LVec(LIdx);

        CurGridCoord = GridCoords( Lgoal, Kgoal, : );

        CurX = CurGridCoord(2) + JVec;  % this could be better for poorly misaligned sensors, should step to the grid right, not sensor right
        CurY = CurGridCoord(1) + IVec;
        CurInterp = Interpolant( {CurX, CurY, 1:4} );

        LF( :,:, LIdx,KIdx, : ) = CurInterp;
    end
    if( mod(KIdx, floor(length(KVec)/10)) == 0 )
        fprintf('.');
    end
end
fprintf(' done\n');
fprintf('Decode took %.1f s\n', toc( DecodeTime ));

%---Dehex image---
fprintf('Dehexing...');
deHexTime = tic;
switch( lower(DecodeOptions.DehexMethod) )
    case 'compact'
        % space-friendly version, throws away some high-freq during dehex
        DecodeOptions.DecodeAspect = sqrt(3)/2;
        ShiftRow = LensletGridModel.FirstPosShiftRow;
        Slice = LF(:,:,ShiftRow:2:end,:,:);
        Interpolant = griddedInterpolant( Slice );
        Interpolant.Method = 'linear';
        Interpolant.ExtrapolationMethod = 'nearest';
        SliceShifted = Interpolant( {1:size(Slice,1), 1:size(Slice,2), 1:size(Slice,3), -0.5+ (1:size(Slice,4)), 1:4} );
        LF(:,:,ShiftRow:2:end,:,:) = SliceShifted;
    otherwise
        error('LFDecodeLensletImageProj: unrecognised DehexMethod ''%s''; only ''compact'' is supported', DecodeOptions.DehexMethod);
end
fprintf(' done\n');
fprintf('Dehex took %.1f s\n', toc( deHexTime ));

% Mask off corner pixels
LF = LFCutoutLensletSimple( LF, IJradius);

%---Slice out LFWeight if it was requested---
DecodeOptions.NWeightChans = 1;  % one weight channel, from the white image

if( nargout >= 2 )
    LFWeight = LF(:,:,:,:,DecodeOptions.NColChans+1:end);
    LFWeight = LFWeight./max(LFWeight(:));
    LF = LF(:,:,:,:,1:DecodeOptions.NColChans);
end

end
