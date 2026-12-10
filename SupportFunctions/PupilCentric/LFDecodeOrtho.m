% LFDecodeOrtho - decode a white image on the unprojected lenslet grid, for finding the exit pupil
%
% Usage:
%     LF = LFDecodeOrtho( LFRaw, OutputSize, GridCoords, LensletGridModel, BlackLevel, DemosaicOrder )
%
% Used by LFFindExitPupil. Decodes a raw white image to 4D, sampling OutputSize s,t samples around
% each lenslet centre in GridCoords, then dehexes by shifting alternate rows.
%
% Inputs:
%     LFRaw : raw white image
%     OutputSize : number of t and s samples, odd
%     GridCoords : lenslet centres in pixels, as built by LFBuildHexGrid; top left is 1,1
%     LensletGridModel : lenslet grid model, for UMax, VMax and FirstPosShiftRow
%     BlackLevel, DemosaicOrder : sensor black level and Bayer order, from the metadata
%
% Output:
%     LF : light field, index order [t,s,v,u,c]
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFFindExitPupil, LFDecodeLensletImageProj

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer
% 2026: black level and Bayer order from the metadata, previously 32 and 'grbg' for every camera

function LF = LFDecodeOrtho(LFRaw,OutputSize,GridCoords,LensletGridModel,BlackLevel,DemosaicOrder)


    IVec = -floor((OutputSize(1)-1)/2):floor((OutputSize(1)-1)/2); % i,j samples to interpolate out; 0,0 is center of lenslet
    JVec = -floor((OutputSize(2)-1)/2):floor((OutputSize(2)-1)/2);

    %---Normalise image intensity---
    fprintf('Devignetting... ')
    LFRaw = LFRaw - BlackLevel;
    LFRaw = LFConvertToFloat(LFRaw);
    LFRaw = LFRaw ./ max(LFRaw(:)); % todo!
    LFRaw = min(1,LFRaw); % clips

    %---Demosaic image---
    LFRaw = round(LFRaw * 2^16);
    LFRaw = cast(LFRaw,'uint16');
    LFRaw = demosaic(LFRaw, DemosaicOrder);
    LFRaw = LFConvertToFloat(LFRaw);

    % --- Decode image---
    %---interp by shifting around individual lenslet images---
    KVec = 1:LensletGridModel.UMax;
    LVec = 1:LensletGridModel.VMax;
    NChans = size(LFRaw,3);

    LFSize = [length(JVec),length(IVec),length(LVec),length(KVec),NChans];
    LF = zeros(LFSize,'single');

    Interpolant = griddedInterpolant( LFRaw(:,:,:) );
    Interpolant.Method = 'linear';
    Interpolant.ExtrapolationMethod = 'nearest';

    fprintf('\nDecoding to 4D...');

    for KIdx = 1:length(KVec)
        Kgoal = KVec(KIdx);
        for LIdx = 1:length(LVec)
            Lgoal = LVec(LIdx);

            CurGridCoord = GridCoords( Lgoal, Kgoal, : );

            CurX = CurGridCoord(2) + JVec;  % this could be better for poorly misaligned sensors, should step to the grid right, not sensor right
            CurY = CurGridCoord(1) + IVec;
            CurInterp = Interpolant( {CurX, CurY, 1:NChans} );

            LF( :,:, LIdx,KIdx, : ) = CurInterp;
        end
        if( mod(KIdx, floor(length(KVec)/10)) == 0 )
            fprintf('.');
        end
    end

    % ---Dehex image ---

    ShiftRow = LensletGridModel.FirstPosShiftRow;
    Slice = LF(:,:,ShiftRow:2:end,:,:);
    Interpolant = griddedInterpolant( Slice );
    Interpolant.Method = 'linear';
    Interpolant.ExtrapolationMethod = 'nearest';
    SliceShifted = Interpolant( {1:size(Slice,1), 1:size(Slice,2), 1:size(Slice,3), -0.5+ (1:size(Slice,4)), 1:NChans} );
    LF(:,:,ShiftRow:2:end,:,:) = SliceShifted;
