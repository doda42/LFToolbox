%todo: doc

function LFUtilCalVisualisation( InputCalPath,CalVisOptions, CalFileOptions )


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
end

if any( cellfun(@(c) isequal(c, 'Pose'),CalVisOptions.visTasks))  

    optC_cr = LFoptimiseEstimatedPoses( CalVisOptions, CalInfo, 0.5, []);
  
end

   % DispSamplingPattern(NormTerm, H, H2, CalInfo.CalOptions)
disp('Visualisation tasks complete');





