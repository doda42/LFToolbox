function LFVisCalibrationError(CalVisOptions,CalInfo)

% Collect Ray to Point errors
RMSE = CalInfo.ReprojectionError.RMSE;
SSE = CalInfo.ReprojectionError.SSE;
SSE_ST = CalInfo.ReprojectionError.SSE_ST;

%% Display optimisation parameter evolution

figure;
chart = bar3(SSE_ST(:,:,1), 1);
% caxis([0,2e-6])
% colormap('gray')
colorbar();
% title('Ray-Point SSE (m) across sub-aperture views');
for k = 1:length(chart)
    zdata = chart(k).ZData;
    chart(k).CData = zdata * log(10);
    chart(k).FaceColor = 'interp';        
end

% chart.EdgeColor = deal('w');
[r,c] = find(isnan(SSE_ST));
for i=1:numel(r)
    r_ = r(i);
    c_ = c(i);
    chart(c_).CData(6*(r_-1)+1:6*r_, :) = nan;
end

xlim([0,15])
ylim([0,15])
xticks(0:2:14)
yticks(0:2:14)
xlabel('S');
ylabel('T');
zlabel('SSE (m)');
axis tight

SaveFname = fullfile(CalVisOptions.outputPath, 'subapBar3'); 
print(SaveFname,'-depsc2','-r300'); 

figure;

surf(SSE_ST(:,:,1));
colorbar();
% caxis([0,2e-6])
% set(gca,'ZScale','log')
% title('Ray-Point SSE (m) across sub-aperture views');

xlim([0,15])
ylim([0,15])
xticks(0:2:14)
yticks(0:2:14)
xlabel('S');
ylabel('T');
zlabel('SSE (m)');
axis tight

print('subapSurf','-depsc2','-r300');


end
