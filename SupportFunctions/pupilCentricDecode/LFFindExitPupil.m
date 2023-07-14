function [LensletGridModel] = LFFindExitPupil(LFRaw, GridCoords, LensletGridModel)

% Finds exit pupil gradient from Lytro white image for use with Pupil
% Centric calibration model and decode
% INPUTS - RAW  white image, Grid centre Coordinates, Lenslet grid model
% NOTE: REmove gradient choice after analysis

Du = LensletGridModel.Du;

%% Decode raw white image suitable for exit pupil detection in vertical EPI
if ~strcmp(LensletGridModel.XPmethod,'metadata')
    
    %---Perform ortho decode, use oversize (s,t) to find vignetting pattern
    OutputSize = [LensletGridModel.decodeSizeST + 2,LensletGridModel.decodeSizeST + 2];
    LF = LFDecodeOrtho(LFRaw,OutputSize,GridCoords,LensletGridModel);
    
    %% Find gradient of XP in EPI
    
    lf0 = round((size(LF) + 1) /2);
    EPIv = rgb2hsv(squeeze(LF(:,lf0(2),:,lf0(4),1:3)));
    EPIh = rgb2hsv(squeeze(LF(lf0(1),:,lf0(3),:,1:3)));
    
    % Upsample EPI to allow for finer gradient estimation
    resizeScale = 100;
    EPIbigV = imresize(EPIv(:,:,3),[size(EPIv,1) * resizeScale,size(EPIv,2)],'Dither',true);
    [~,Gy] = imgradientxy(EPIbigV); % Sobel filter
    EPIbigH = imresize(EPIh(:,:,3),[size(EPIh,1) * resizeScale,size(EPIh,2)],'Dither',true);
    [~,Gx] = imgradientxy(EPIbigH); % Sobel filter
    
    %  X-correlation of 1D slices of EPI
    
    IDXstep = 1; % Microlenses indices to move across k per correlation
    Kshift = 100; % Horizontal microlenses indices between slices for X-correlation
    Lshift = 100; % Vertical microlens indices between slices for X-correlation
    StartIDXv = 100; % Remove noisy edges from calculation
    StartIDXh = 100;
    EndIDXv = size(Gy,2) - StartIDXv - Lshift;
    EndIDXh = size(Gx,2) - StartIDXh - Kshift;
    
    % Find shift in L using NCC
    Jshift = [];
    Ldata = [];
    Lcorr = [];
    ii= 1;
    for stepIdx = StartIDXv:IDXstep:EndIDXv
	    [cy,~] = xcorr(Gy(:,stepIdx),Gy(:,stepIdx + Lshift),'normalized');
	    [corr,Idx] = max(cy);
	    Lcorr(ii) = corr;
	    Jshift(ii) = abs(eps + ((length(cy) + 1)/2-Idx)/resizeScale);
	    Ldata(ii) = stepIdx + Lshift/2;
	    ii = ii + 1;
    end
    
    % Find shift in K using NCC
    Ishift = [];
    Kdata = [];
    ii= 1;
    for stepIdx = StartIDXh:IDXstep:EndIDXh
	    [cx,~] = xcorr(Gx(:,stepIdx),Gx(:,stepIdx + Kshift),'normalized');
	    [corr,Idx] = max(cx);
	    Kcorr(ii) = corr;
	    Ishift(ii) = abs(eps +((length(cx) + 1)/2-Idx)/resizeScale);
	    Kdata(ii) = stepIdx + Kshift/2;
	    ii = ii + 1;
    end
    
    % Filter outlier observations using moving average filter
    
    Ishift = filloutliers(Ishift,'nearest','movmedian',9,'ThresholdFactor',2);
    Jshift = filloutliers(Jshift,'nearest','movmedian',9,'ThresholdFactor',2);
    
    % NOTE: We will enforce a single value for XPz made from vert and horiz
    % measurements. This will be scaled by respective px/MLA centre spacing
    % distances
    XPgH = Kshift./Ishift;
    XPgV = Lshift./Jshift;
    
    XPgH = filloutliers(XPgH,'nearest','median','ThresholdFactor',3);
    XPgV = filloutliers(XPgV,'nearest','median','ThresholdFactor',3);
    
%     % Curve fits (Check RANSAC_LFFindExitPupil.m for polynomial and RANSAC implementation)
%     
    [linModV,Vs] = polyfit(Ldata,XPgV,2);
    linGradV = polyval(linModV,Ldata,Vs);
    
    [linModH,Hs] = polyfit(Kdata,XPgH,2);
    linGradH = polyval(linModH,Kdata,Hs);
    
    % Blend estimates using Complementary Filter and strength of ZNCC
    WmeanH = sum(XPgH .* Kcorr)/sum(Kcorr);
    WmeanV = sum(XPgV .* Lcorr)/sum(Lcorr);
        
    if strcmp(LensletGridModel.XPmethod,'dualGradient')
    % Use mean values of vert and horiz
        LensletGridModel.XPgradH = WmeanH;
        LensletGridModel.XPgradV = WmeanV;
        LensletGridModel.XPz = [WmeanH * LensletGridModel.HSpacing * Du,WmeanV * LensletGridModel.VSpacing * Du];
    elseif strcmp(LensletGridModel.XPmethod,'singleGradient')
    % Use single value of XPz
%         LensletGridModel.XPz = WmeanH * LensletGridModel.HSpacing * Du;
        LensletGridModel.XPz = ((WmeanH * LensletGridModel.HSpacing) + (WmeanV * LensletGridModel.VSpacing)) * Du/2;
        LensletGridModel.XPgradH = LensletGridModel.XPz/(LensletGridModel.HSpacing * Du);
        LensletGridModel.XPgradV = LensletGridModel.XPz/(LensletGridModel.VSpacing * Du);
    end

else 
% Use metadata XPz
    LensletGridModel.XPz = LensletGridModel.XPzMeta;
    LensletGridModel.XPgradH = LensletGridModel.XPzMeta/(LensletGridModel.HSpacing * Du);
    LensletGridModel.XPgradV = LensletGridModel.XPzMeta/(LensletGridModel.VSpacing * Du);
end

%% Display results
doPlot = 0;
if doPlot

    figure;
    subplot(2,2,1)
    plot(Ldata,XPgV,'b*');hold on
    plot(Ldata,linGradV,'r','Linewidth',2);
    plot(Ldata(round(length(Ldata)/2)),LensletGridModel.XPgradV,'k+','Markersize',20);

    title('Exit pupil gradient across vertical FOV');
    xlabel('Vertical FOV - microlenses');
    ylabel('Exit pupil gradient');
    
    subplot(2,2,2)
    plot(Ldata,Lcorr,'b*');hold on
    title('ZNCC in Vertical Gradient');
    xlabel('Vertical FOV - microlenses');
    ylabel('Exit pupil gradient correlation');
    
    subplot(2,2,3)
    plot(Kdata,XPgH,'b*');hold on
    plot(Kdata,linGradH,'r','Linewidth',2);
    plot(Kdata(round(length(Kdata)/2)),LensletGridModel.XPgradH,'k+','Markersize',20);
    title('Exit pupil gradient across horizontal FOV');
    xlabel('Horizontal FOV - microlenses');
    ylabel('Exit pupil gradient');
    
    subplot(2,2,4)
    plot(Kdata,Kcorr,'r*');hold on
    title('ZNCCn in Horizontal Gradient');
    xlabel('Horizontal FOV - microlenses');
    ylabel('Exit pupil gradient correlation');
    
    % Convert gradient to depth (REMOVE)
    XPz = LensletGridModel.XPz;
    fprintf('Exit pupil found using: ')
    disp(LensletGridModel.XPmethod)
    fprintf('\n');
    fprintf('XP vertical gradient estimate = ');
    disp(LensletGridModel.XPgradV);
    fprintf('XP horizontal gradient estimate = ');
    disp(LensletGridModel.XPgradH);
    fprintf('\n XPz estimate = ');
    disp(XPz)
    fprintf('\n Metadata XPz estimate = ');
    disp(LensletGridModel.XPzMeta)
    fprintf('\n');
    
    
    % Plot EPIs
    figure;
    subplot(2,1,1)
    imagesc(EPIh(:,:,3));hold on

    title('Horizontal Epipolar Slice through image centre');
    xlabel('i');
    ylabel('k');

    subplot(2,1,2)
    imagesc(EPIv(:,:,3));hold on

    title('Vertical Epipolar Slice through image centre');
    xlabel('j');
    ylabel('l');
    colormap gray
    
end

end
