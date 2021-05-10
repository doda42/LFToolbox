%todo: doc

function CalVisOptions = LFUtilCalVisualisation( InputCalPath, CalVisOptions, CalFileOptions )


%---Tweakables---
InputCalPath = LFDefaultVal('InputCalPath', '.');
CalFileOptions = LFDefaultField( 'FileOptions', 'WorkingPath', InputCalPath );

%---Parse inputs and find files---
%todo: modify to allow visualisation of two or more calibrations for
%comparison

% load json
CalInfo = jsondecode(fileread(CalVisOptions.jsonPath));
CameraModel = CalInfo.CameraModel;
CalOptions = CalInfo.CalOptions;
% Call visualisation functions as desired
if any( cellfun(@(c) isequal(c, 'VCam'),CalVisOptions.visTasks))  
    LFVisVirtualCam(CameraModel,CalOptions) 
    %todo: modify this to show 3D virtual camera array
end

if any( cellfun(@(c) isequal(c, 'Pose'),CalVisOptions.visTasks))  
    CalVisOptions = LFoptimiseEstimatedPoses( CalVisOptions, CalInfo, 0.5, []); 
end
if any( cellfun(@(c) isequal(c, 'Phase'),CalVisOptions.visTasks))  
    LFVisSamplingPattern(CameraModel,CalOptions)
end
if any( cellfun(@(c) isequal(c, 'PCcam'),CalVisOptions.visTasks))  
    LFVisCameraModel(CameraModel,CalOptions)
end

   % DispSamplingPattern(NormTerm, H, H2, CalInfo.CalOptions)
disp('Visualisation tasks complete');





