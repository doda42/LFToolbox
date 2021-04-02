
clc; clearvars; close all
addpath(genpath('/Volumes/dougBrain1/Plenoptoscope/LFDistortion/MOD_LFToolbox0.4'))
addpath(genpath('/Volumes/dougBrain1/Plenoptoscope/LFDistortion/PCmodel'))
addpath(genpath('/Volumes/dougBrain1/Plenoptoscope/LFDistortion/Posechecking/URScript'))
%% Pose verification
inputPath = '/Volumes/dougBrain1/Plenoptoscope/CalibrationData/LytroDatasets/Images/';
dataset = 'Localise/';
calDataset = sprintf('%s%s',inputPath,dataset);
inputSuffix ='__Decoded_Thumb.png';

aspectRatio = sqrt(3)/2;
% 2336
% dataset2 = '2019SeptCal_UR_Bsub/';
% 
% far = imread(sprintf('%s%sIMG_2336%s',inputPath,dataset,inputSuffix));
% figure;
% imshow(far)
images = [2354,2355,2356];
for i = 1: length(images)    
  imageFileName = sprintf('IMG_%d', images(i));
  imageFileNames{i} = sprintf('%s%s%s%s',inputPath,dataset,imageFileName,inputSuffix); 
end
[imagePoints,boardSize,imagesUsed] = detectCheckerboardPoints(imageFileNames);
% imagePoints(:,2,:) = imagePoints(:,2,:) * sqrt(3)/2;
imageFileNames = imageFileNames(imagesUsed);
for i = 1:numel(imageFileNames)
  I = imread(imageFileNames{i});
  subplot(2, 2, i);
  imshow(I);
  hold on;
  daspect([aspectRatio,1,1]);
  plot(imagePoints(:,1,i),imagePoints(:,2,i),'ro');
end
%% Find key points and interesection of 
centre = zeros(size(imagePoints,1),2);
for i = 1:size(imagePoints,1)
    xPts = squeeze(imagePoints(i,1,:));
    yPts = squeeze(imagePoints(i,2,:));
    yPts = yPts * aspectRatio;
    [xc,yc,R,a] = circfit2(xPts,yPts);
    centre(i,:) = [xc,yc / aspectRatio ];
    radius(i) = R ;
end

%% Determine 
radIm = mean(radius);
centIm = mean(centre);
squareSizeImY = sqrt((imagePoints(end,1,1) - imagePoints(end-1,1,1))^2 + (imagePoints(end,2,1) - imagePoints(end-1,2,1))^2)
squareSizeImX = sqrt((imagePoints(end,1,1) - imagePoints(end-6,1,1))^2 + (imagePoints(end,2,1) - imagePoints(end-6,2,1))^2)
squareSizeRealX = 16.1;
squareSizeRealY = 15.9;
pix2mm = [squareSizeImX/squareSizeRealX,squareSizeImY/squareSizeRealY]
CSoffsetIm = [(imagePoints(end,1,1) - centIm(1)),(imagePoints(end,2,1) - centIm(2))]
CSoffsetMM = CSoffsetIm ./ pix2mm
%% 
figure;
im = imread(imageFileNames{1});
imshow(im);hold on;
daspect([aspectRatio,1,1]);
plot(centre(:,1),centre(:,2),'+m','markerSize',5);
plot(centIm(1),centIm(2),'+y','markerSize',20);
plot([imagePoints(end,1,1),imagePoints(end-1,1,1)],[imagePoints(end,2,1),imagePoints(end-1,2,1)],'r')
plot(imagePoints(:,1,1),imagePoints(:,2,1),'ro');
plot(imagePoints(:,1,2),imagePoints(:,2,2),'bo');
plot(imagePoints(:,1,3),imagePoints(:,2,3),'ko');




% poses = LFVisualisePoses(RobotScript);
% LFCalDispEstPoses(calDataset, CalOptions, [], [] )
% MOD_LFCalDispEstPoses(calDataset, CalOptions, 0.5, [] )

