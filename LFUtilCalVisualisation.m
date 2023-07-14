%todo: doc

function CalVisOptions = LFUtilCalVisualisation( InputCalPath, CalVisOptions, FileOptions )


%---Tweakables---
InputCalPath = LFDefaultVal('InputCalPath', '.');
FileOptions = LFDefaultField( 'FileOptions', 'WorkingPath', InputCalPath );
CalVisOptions = LFDefaultField( 'CalVisOptions', 'TableSetupEstimate', false );
CalVisOptions = LFDefaultField( 'CalVisOptions', 'visTasks', [] );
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
%     setDefaultPlotValues(5,5)  % todo[doug]: generates error; missing file?
   
    CalVisOptions = LFestCalibrationSetup(CalVisOptions, CalInfo);
    CalVisOptions = LFVisEvaluatePoses(CalVisOptions, CalInfo.EstCamPosesV); 
end
if any( cellfun(@(c) isequal(c, 'Phase'),CalVisOptions.visTasks)) 
%     setDefaultPlotValues(3,3)
    LFVisSamplingPattern(CameraModel,CalOptions)
end
if any( cellfun(@(c) isequal(c, 'PCcam'),CalVisOptions.visTasks))  
%     setDefaultPlotValues(3,3)
    CalVisOptions = LFVisCameraModel(CalVisOptions,CameraModel,CalOptions);
end
if any( cellfun(@(c) isequal(c, 'STError'),CalVisOptions.visTasks))
%     setDefaultPlotValues(2.5,2.5)
    LFVisCalibrationError(CalVisOptions,CalInfo)
end
if any( cellfun(@(c) isequal(c, 'ReProj'),CalVisOptions.visTasks))
%     setDefaultPlotValues(3.5,3.5)
    LFCalcReProjError(CameraModel,CalOptions)
end



TimeStamp = datestr(now,'ddmmmyyyy_HHMMSS');
GeneratedByInfo = struct('mfilename', mfilename, 'time', TimeStamp, 'VersionStr', LFToolboxVersion);
SaveFname = fullfile(CalVisOptions.outputPath, 'CalVisOptions.json');
fprintf('\nSaving to %s\n', SaveFname);

LFWriteMetadata(SaveFname, LFVar2Struct(GeneratedByInfo, CalVisOptions));

disp('Visualisation tasks complete');





