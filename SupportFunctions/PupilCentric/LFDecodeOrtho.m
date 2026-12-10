% This Function decodes a RAW lightfield into 4D using a regular orthogonal
% grid of lenslet centres. The extent of the angular samples of the output
% lightfield is specified.


% DEV NOTES: 
% 1. Variable decode size functionality could be incorporated into
%    standard function to allow for all decodes. If so, default paramters
%    should be included.
%  
% 2. Parsing should be added to accept only odd sized integers as decode size



% INPUTS: LFRaw - Bayer Mosiacked RGB 2D x 1 channel images
%       OutputSize - Size in odd integer (s,t) samples of desired output lightfield. Spatial extents (u,v) set by grid
%       GridCoords - 2D vector of calculated lenslet centre coordinates
%                   in RAW pixels. Coordinate system: Top Left = 1,1
%       LensletGridModel - Lenslet grid metadata including offsets,
%                   rotations and centre spacings
% OUTPUTS: LF - 4D light field as array (T,S,V,U,n) of n colour channels.
%          size in s and t coordinated is determined by 'OutputSize'
%          argument.

function LF = LFDecodeOrtho(LFRaw,OutputSize,GridCoords,LensletGridModel,BlackLevel,DemosaicOrder)

    
    IVec = -floor((OutputSize(1)-1)/2):floor((OutputSize(1)-1)/2); % i,j samples to interpolate out; 0,0 is center of lenslet
    JVec = -floor((OutputSize(2)-1)/2):floor((OutputSize(2)-1)/2);

    %---Normalise image intensity---
    fprintf('Devignetting... ')
    LFRaw = LFRaw - BlackLevel;
    LFRaw = LFConvertToFloat(LFRaw);
    LFRaw = LFRaw ./ max(LFRaw(:)); % todo!
    LFRaw = min(1,LFRaw); % clips

    %---Demosiac image---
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
