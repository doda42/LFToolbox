function [LF, LFWeight, DecodeOptions, LFRaw] = LFDecodeLensletImageProj( LensletImage, WhiteImg, LensletGridModel, DecodeOptions )

% Decode appropriate for Pupil Centric camera model
% INPUTS - RAW image to decode, White image from Lytro , Grid model including exit pupil gradients
% OUTPUTS - Decoded 4D light field to projected lenslet grid

%DEV NOTES:
% 1. This function uses obsoleted method of colour correction and
% interpolation. The method of lenslet grid projection should be added to
% standard Toolbox function 'LFDecodeLensletImageDirect.m'as an option.
% 2. This function calls 'LFCutoutLensletSimple.m' to trim redundant
% information from around decoded sub image. This may be improved upon in
% latest release.
% Magic numbers for 'IVec, Jvec' should be programatically decided to allow for other camera types


%---Tweakables---
DecodeOptions = LFDefaultField( 'DecodeOptions', 'DehexMethod', 'compact' ); %'fast', 'triangulation', 'barycentric', 'none'
% todo[refactor]: accept a Precision parameter, 'single' or 'double'

IVec = -7:7; % i,j samples to interpolate out; 0,0 is center of lenslet
JVec = -7:7;


%---Devignette image---

fprintf('Devignetting... ');
WhiteImg = WhiteImg - 32;
WhiteImg = LFConvertToFloat(WhiteImg);
LFRaw = LensletImage;
LFRaw = LFRaw - 32;
LFRaw = LFConvertToFloat(LFRaw);
LFRaw = LFRaw ./ WhiteImg;
LFRaw = round(LFRaw * 2^16);
LFRaw = cast(LFRaw,'uint16');

%---Demosiak image---
LFRaw = demosaic(LFRaw, 'grbg');
LFRaw = LFConvertToFloat(LFRaw);
LFRaw = LFRaw ./ max(LFRaw(:));

LFRaw(:,:,4) = WhiteImg;
DecodeOptions.NColChans = 3;

%---Find a new grid based on physcial lenslet/pixel sizes---
fprintf('\nFinding new grid....');

%Use projected lenslet centres determined from Exit Pupil depth
[GridCoords] = LFBuildProjHexGrid( LensletGridModel);


%% --- Decode image---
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
DecodeTime = toc( DecodeTime )

%% ---Dehex image ---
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
	case 'lossless'
		% space-unfriendly version, keeps all freq content but uses 2x memory
		% Just use convolution to fill in the blanks
		% NOTE: Find a memory effective way of working with LF / LF2
		DecodeOptions.DecodeAspect = 2*sqrt(3)/2;
		
		ShiftRow = LensletGridModel.FirstPosShiftRow;
		UnshiftRow = max(1,(ShiftRow-1));
		
		SSlice = LF(:,:,ShiftRow:2:end,:,:);
		USlice = LF(:,:,UnshiftRow:2:end,:,:);
		
		LF2 = zeros([LFSize(1:3), size(SSlice,4)*2, LFSize(5)], 'like', LF);
		LF2(:,:,ShiftRow:2:end,2:2:end,:) = SSlice;
		LF2(:,:,UnshiftRow:2:end,1:2:end,:) = USlice;
		
		w = zeros(size(LF2(:,:,:,:,1)), 'single');
		w(:,:,ShiftRow:2:end,2:2:end,:) = 1;
		w(:,:,UnshiftRow:2:end,1:2:end,:) = 1;
		LF2(:,:,:,:,4) = w;
		
		h = ones(1,1,1,3,1);
		C = convn(LF2,h,'same');
		LF2 = C./C(:,:,:,:,4);
        LF = LF2;
        clear LF2
        
	otherwise
		warning('Unrecognized dehex method');
end
fprintf(' done\n');
deHexTime = toc(deHexTime)

% Mask off corner pixels 
LF = LFCutoutLensletSimple( LF, 7);

%---Slice out LFWeight if it was requested---
% Hacky!! Remove ASAP
DecodeOptions.NWeightChans = 1;

if( nargout >= 2 )
    LFWeight = LF(:,:,:,:,DecodeOptions.NColChans+1:end);
    LFWeight = LFWeight./max(LFWeight(:));
    LF = LF(:,:,:,:,1:DecodeOptions.NColChans);
end

end
