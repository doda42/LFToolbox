%todo: doc

function CalVisOptions = LFUtilCalVisualisation( InputCalPath, CalVisOptions, CalFileOptions )


%---Tweakables---
InputCalPath = LFDefaultVal('InputCalPath', '.');
CalFileOptions = LFDefaultField( 'FileOptions', 'WorkingPath', InputCalPath );

%---Parse inputs and find files---
%todo: modify to allow visualisation of two or more calibrations for
%comparison

% load json
CalInfo = LFReadMetadata(CalVisOptions.jsonPath);
CameraModel = CalInfo.CameraModel;
CalOptions = CalInfo.CalOptions;
% Call visualisation functions as desired
if any( cellfun(@(c) isequal(c, 'VCam'),CalVisOptions.visTasks))  
    LFVisVirtualCam(CameraModel,CalOptions) 
    %todo: modify this to show 3D virtual camera array
end

if any( cellfun(@(c) isequal(c, 'Pose'),CalVisOptions.visTasks)) 
    setDefaultPlotValues(5,5)
    CalVisOptions = LFestCalibrationSetup(CalVisOptions, CalInfo);
%     CalVisOptions = LFoptimiseEstimatedPoses( CalVisOptions, CalInfo, 0.5, []); 
end
if any( cellfun(@(c) isequal(c, 'Phase'),CalVisOptions.visTasks)) 
    setDefaultPlotValues(3,3)
    LFVisSamplingPattern(CameraModel,CalOptions)
end
if any( cellfun(@(c) isequal(c, 'PCcam'),CalVisOptions.visTasks))  
    setDefaultPlotValues(3,3)
    LFVisCameraModel(CameraModel,CalOptions)
end
if any( cellfun(@(c) isequal(c, 'STError'),CalVisOptions.visTasks))
    setDefaultPlotValues(2.5,2.5)
    LFVisCalibrationError(CalInfo)
end
if any( cellfun(@(c) isequal(c, 'ReProj'),CalVisOptions.visTasks))
    setDefaultPlotValues(3.5,3.5)
    LFCalcReProjError(CameraModel,CalOptions)
end

disp('Visualisation tasks complete');





