% LFFindExitPupil - estimate the exit pupil's position from a white image, for the pupil-centric model
%
% Usage:
%     LensletGridModel = LFFindExitPupil( WhiteImage, GridCoords, LensletGridModel, BlackLevel, DemosaicOrder )
%
% Called by LFBuildProjLensletGridModel. Lenslet images under a white image are vignetted by the
% main lens's exit pupil, and the vignetting pattern shifts across the sensor by an amount that
% depends on the exit pupil's distance. This function decodes the white image, measures that shift
% in horizontal and vertical epipolar images by cross-correlating gradient profiles a fixed number of
% lenslets apart, and converts it to exit pupil gradients.
%
% Inputs:
%     WhiteImage : raw white image
%     GridCoords : lenslet centres, as built by LFBuildHexGrid
%     LensletGridModel : lenslet grid model, including
%            .XPmethod : 'singleGradient' (one exit pupil distance from both directions),
%                        'dualGradient' (separate horizontal and vertical estimates), or 'metadata'
%                        (use the camera's reported exit pupil distance, .XPzMeta)
%            .Du : microlens array to sensor distance, in metres
%     BlackLevel, DemosaicOrder : sensor black level and Bayer order, from the white image's metadata
%
% Outputs:
%     LensletGridModel with added fields
%            .XPz : exit pupil distance, in metres; two values for 'dualGradient'
%            .XPgradH, .XPgradV : exit pupil gradients, horizontal and vertical
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFBuildProjLensletGridModel, LFDecodeOrtho, LFUtilProcessWhiteImages

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer
% 2026: black level and Bayer order from the white image's metadata; unused curve fit and plotting removed

function LensletGridModel = LFFindExitPupil( WhiteImage, GridCoords, LensletGridModel, BlackLevel, DemosaicOrder )

%---Tweakables---
ResizeScale = 100;   % upsampling of the epipolar images, for sub-pixel shift estimates
IdxStep = 1;         % lenslets to step between correlations
KShift = 100;        % horizontal lenslets between the two correlated profiles
LShift = 100;        % vertical lenslets between the two correlated profiles
StartIdxV = 100;     % lenslets to skip at the edges, where the estimate is noisy
StartIdxH = 100;

Du = LensletGridModel.Du;
fprintf('Calculating Exit Pupil Gradient using %s method...\n', LensletGridModel.XPmethod);

if( strcmp(LensletGridModel.XPmethod, 'metadata') )
    %---Use the exit pupil distance from the metadata---
    LensletGridModel.XPz = LensletGridModel.XPzMeta;
    LensletGridModel.XPgradH = LensletGridModel.XPzMeta/(LensletGridModel.HSpacing * Du);
    LensletGridModel.XPgradV = LensletGridModel.XPzMeta/(LensletGridModel.VSpacing * Du);
else
    %---Decode the white image, with extra s,t samples to take in the whole vignetting pattern---
    OutputSize = [LensletGridModel.decodeSizeST + 2, LensletGridModel.decodeSizeST + 2];
    LF = LFDecodeOrtho( WhiteImage, OutputSize, GridCoords, LensletGridModel, BlackLevel, DemosaicOrder );

    %---Epipolar images through the centre, brightness only---
    LFCentre = round((size(LF) + 1) /2);
    EPIV = rgb2hsv(squeeze(LF(:,LFCentre(2),:,LFCentre(4),1:3)));
    EPIH = rgb2hsv(squeeze(LF(LFCentre(1),:,LFCentre(3),:,1:3)));

    %---Upsample and take gradients along the angular axis---
    EPIBigV = imresize(EPIV(:,:,3), [size(EPIV,1) * ResizeScale, size(EPIV,2)], 'Dither', true);
    [~, GradV] = imgradientxy(EPIBigV);  % Sobel, gradient along the first axis
    EPIBigH = imresize(EPIH(:,:,3), [size(EPIH,1) * ResizeScale, size(EPIH,2)], 'Dither', true);
    [~, GradH] = imgradientxy(EPIBigH);

    %---Shift between profiles LShift lenslets apart, vertical---
    StepsV = StartIdxV:IdxStep:(size(GradV,2) - StartIdxV - LShift);
    JShift = zeros(1, numel(StepsV));
    LCorr = zeros(1, numel(StepsV));
    for( ii = 1:numel(StepsV) )
        StepIdx = StepsV(ii);
        CorrV = xcorr(GradV(:,StepIdx), GradV(:,StepIdx + LShift), 'normalized');
        [LCorr(ii), Idx] = max(CorrV);
        JShift(ii) = abs(eps + ((length(CorrV) + 1)/2 - Idx)/ResizeScale);
    end

    %---Shift between profiles KShift lenslets apart, horizontal---
    StepsH = StartIdxH:IdxStep:(size(GradH,2) - StartIdxH - KShift);
    IShift = zeros(1, numel(StepsH));
    KCorr = zeros(1, numel(StepsH));
    for( ii = 1:numel(StepsH) )
        StepIdx = StepsH(ii);
        CorrH = xcorr(GradH(:,StepIdx), GradH(:,StepIdx + KShift), 'normalized');
        [KCorr(ii), Idx] = max(CorrH);
        IShift(ii) = abs(eps + ((length(CorrH) + 1)/2 - Idx)/ResizeScale);
    end

    %---Reject outliers, convert to gradients---
    IShift = filloutliers(IShift, 'nearest', 'movmedian', 9, 'ThresholdFactor', 2);
    JShift = filloutliers(JShift, 'nearest', 'movmedian', 9, 'ThresholdFactor', 2);

    XPGradH = KShift./IShift;
    XPGradV = LShift./JShift;

    XPGradH = filloutliers(XPGradH, 'nearest', 'median', 'ThresholdFactor', 3);
    XPGradV = filloutliers(XPGradV, 'nearest', 'median', 'ThresholdFactor', 3);

    %---Combine, weighting each estimate by its correlation---
    WMeanH = sum(XPGradH .* KCorr)/sum(KCorr);
    WMeanV = sum(XPGradV .* LCorr)/sum(LCorr);

    switch( LensletGridModel.XPmethod )
        case 'dualGradient'
            LensletGridModel.XPgradH = WMeanH;
            LensletGridModel.XPgradV = WMeanV;
            LensletGridModel.XPz = [WMeanH * LensletGridModel.HSpacing * Du, WMeanV * LensletGridModel.VSpacing * Du];
        case 'singleGradient'
            % One exit pupil distance from both directions, scaled by each direction's lenslet spacing
            LensletGridModel.XPz = ((WMeanH * LensletGridModel.HSpacing) + (WMeanV * LensletGridModel.VSpacing)) * Du/2;
            LensletGridModel.XPgradH = LensletGridModel.XPz/(LensletGridModel.HSpacing * Du);
            LensletGridModel.XPgradV = LensletGridModel.XPz/(LensletGridModel.VSpacing * Du);
        otherwise
            error('LFFindExitPupil: unknown XPmethod ''%s''', LensletGridModel.XPmethod);
    end
end

fprintf('\n Exit pupil gradient: H %.3f, V %.3f \n', LensletGridModel.XPgradH, LensletGridModel.XPgradV);
end
