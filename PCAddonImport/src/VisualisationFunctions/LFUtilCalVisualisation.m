%todo: doc

function CalVisOptions = LFUtilCalVisualisation( CalVisOptions )
    CalVisOptions = LFDefaultField( 'CalVisOptions', 'visTasks', [] );

    % Load Calibration data as .json
    CalInfo = LFReadMetadata(CalVisOptions.jsonPath);
    CameraModel = CalInfo.CameraModel;
    CalOptions = CalInfo.CalOptions;
    %% Call visualisation functions as desired
    
    if any( cellfun(@(c) isequal(c, 'Pose'),CalVisOptions.visTasks))   
        CalVisOptions = LFHandEyeCalibrate(CalVisOptions, true);
        % CalVisOptions = LFVisEvaluatePoses(CalVisOptions); % Fix reporting
    end
    if any( cellfun(@(c) isequal(c, 'Phase'),CalVisOptions.visTasks)) 
        LFVisSamplingPattern(CameraModel,CalOptions)
    end
    if any( cellfun(@(c) isequal(c, 'PCcam'),CalVisOptions.visTasks))  
        CalVisOptions = LFVisCameraModel(CalVisOptions,CameraModel,CalOptions);
    end
    if any( cellfun(@(c) isequal(c, 'STError'),CalVisOptions.visTasks))
        LFVisCalibrationError(CalVisOptions,CalInfo)
    end
    if any( cellfun(@(c) isequal(c, 'ReProj'),CalVisOptions.visTasks))
        LFCalcReProjError(CameraModel,CalOptions)
    end
    
    
    %% Save CalVisOptions.json
    TimeStamp = datestr(now,'ddmmmyyyy_HHMMSS');
    GeneratedByInfo = struct('mfilename', mfilename, 'time', TimeStamp, 'VersionStr', LFToolboxVersion);
    SaveFname = fullfile(CalVisOptions.outputPath, 'CalVisOptions.json');
    fprintf('\nSaving to %s\n', SaveFname);
    LFWriteMetadata(SaveFname, LFVar2Struct(GeneratedByInfo, CalVisOptions));
    
    disp('Visualisation tasks complete');
end




