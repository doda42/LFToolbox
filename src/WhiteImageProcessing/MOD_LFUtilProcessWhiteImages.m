% LFUtilProcessWhiteImages - process a folder/tree of white images by fitting a grid model to each


% Part of LF Toolbox v0.X released X
% Copyright (c) 2013-2015 Donald G. Dansereau 

function MOD_LFUtilProcessWhiteImages( WhiteImagesPath, FileOptions, GridModelOptions )

%---Defaults---
WhiteImagesPath = LFDefaultVal( 'WhiteImagesPath', 'Cameras' );

FileOptions = LFDefaultField( 'FileOptions', 'SaveResult', true );
FileOptions = LFDefaultField( 'FileOptions', 'ForceRedo', false );
FileOptions = LFDefaultField( 'FileOptions', 'WhiteImageDatabasePath', 'WhiteImageDatabase.mat' );
FileOptions = LFDefaultField( 'FileOptions', 'WhiteMetadataFilenamePattern', '*MOD_*.TXT' );
FileOptions = LFDefaultField( 'FileOptions', 'WhiteRawDataFnameExtension', '.RAW' );
FileOptions = LFDefaultField( 'FileOptions', 'ProcessedWhiteImagenamePattern', '%s.grid.json' );
FileOptions = LFDefaultField( 'FileOptions', 'WhiteImageMinMeanIntensity', 500 );

GridModelOptions = LFDefaultField( 'GridModelOptions', 'Orientation', 'horz' );
GridModelOptions = LFDefaultField( 'GridModelOptions', 'FilterDiskRadiusMult', 1/3 );
GridModelOptions = LFDefaultField( 'GridModelOptions', 'CropAmt', 25 );
GridModelOptions = LFDefaultField( 'GridModelOptions', 'SkipStep', 250 );
GridModelOptions = LFDefaultField( 'GridModelOptions', 'XPmethod', 'metadata' );

DispSize_pix = 160; % size of windows for visual confirmation display
DebugBuildGridModel = false; % additional debug display

%---Load white image info---
fprintf('Building database of white files...\n');
WhiteImageInfo = LFGatherCamInfo( WhiteImagesPath, FileOptions.WhiteMetadataFilenamePattern );

% The Lytro F01 database has two exposures per zoom/focus setting -- this eliminates the darker ones
F01Images = find(strcmp({WhiteImageInfo.CamModel}, 'F01'));
IsF01Image = false(size(WhiteImageInfo));
IsF01Image(F01Images) = true;
ExposureDuration = [WhiteImageInfo.ExposureDuration];
MeanDuration = mean(ExposureDuration(F01Images));
DarkF01Images = find(IsF01Image & (ExposureDuration < MeanDuration));
CamInfoValid = true(size(WhiteImageInfo));
CamInfoValid(DarkF01Images) = false;

%---Tagged onto all saved files---
TimeStamp = datestr(now,'ddmmmyyyy_HHMMSS');
GeneratedByInfo = struct('mfilename', mfilename, 'time', TimeStamp, 'VersionStr', LFToolboxVersion);

%---Iterate through all white images---
fprintf('Processing each white file...\n');
fprintf('Visually confirm the estimated grid centers (red) are a good match to the lenslet centers...\n');

for( iFile = 1:length(WhiteImageInfo) )
    [CurFnamePath, CurFnameBase] = fileparts( WhiteImageInfo(iFile).Fname );
    fprintf('%s [File %d / %d]:\n', fullfile(CurFnamePath,CurFnameBase), iFile, length(WhiteImageInfo));
    
    ProcessedWhiteFname = sprintf( FileOptions.ProcessedWhiteImagenamePattern, CurFnameBase );
    ProcessedWhiteFname = fullfile(WhiteImagesPath, CurFnamePath, ProcessedWhiteFname);
    
    if( ~FileOptions.ForceRedo && exist(ProcessedWhiteFname, 'file') )
        fprintf('Output file %s already exists, skipping.\n', ProcessedWhiteFname);
        % note that the file can still be added to the database, after the if/else/end,
        % unless it's a dark image as detected below
    else
        if( ~CamInfoValid(iFile) )
            fprintf('Dark F01 image, skipping and not adding to database\n');
            continue;
        end
        
        %---Load white image and white image metadata---
        CurMetadataFname = fullfile(WhiteImagesPath, WhiteImageInfo(iFile).Fname);
        CurRawImageFname = LFFindLytroPartnerFile( CurMetadataFname, FileOptions.WhiteRawDataFnameExtension );
        
        WhiteImageMetadata = LFReadMetadata( CurMetadataFname );
        WhiteImageMetadata = WhiteImageMetadata.master.picture.frameArray.frame.metadata;
        ImgSize = [WhiteImageMetadata.image.width, WhiteImageMetadata.image.height];
        switch( WhiteImageInfo(iFile).CamModel )
            case 'F01'
                WhiteImage = LFReadRaw( CurRawImageFname, '12bit' );
                
                %---Detect very dark images in F01 camera---
                if( mean(WhiteImage(:)) < FileOptions.WhiteImageMinMeanIntensity )
                    fprintf('Detected dark image, skipping and not adding to database\n');
                    CamInfoValid(iFile) = false;
                    continue
                end
                
            case 'B01'
                WhiteImage = LFReadRaw( CurRawImageFname, '10bit' );
                
            otherwise
                error('Unrecognized camera model');
        end
        
        %---Initialize grid finding parameters based on metadata---
        GridModelOptions.ApproxLensletSpacing = ...
            WhiteImageMetadata.devices.mla.lensPitch / WhiteImageMetadata.devices.sensor.pixelPitch;
        
        %---Find grid params---REPLACED with Fn.gridBuilder
        [LensletGridModel, GridCoords] = MOD_LFBuildLensletGridModel( WhiteImage, GridModelOptions, DebugBuildGridModel );
        OrthoCoordsX = GridCoords(:,:,1);
        OrthoCoordsY = GridCoords(:,:,2);
        %-------NEW STUFF------
        %---Find exit pupil gradient XPgrad---
        LensletGridModel.XPzMeta = WhiteImageMetadata.devices.lens.exitPupilOffset.z;
        LensletGridModel.du = WhiteImageMetadata.devices.mla.sensorOffset.z;
        [LensletGridModel] = LFFindExitPupil(WhiteImage, GridCoords, LensletGridModel,GridModelOptions);
        %---Build new projected grid---
        [~, GridCoords] = LFBuildProjHexGrid( LensletGridModel);
        GridCoordsX = GridCoords(:,:,1);
        GridCoordsY = GridCoords(:,:,2);
        %---Visual confirmation---
        if( strcmpi(GridModelOptions.Orientation, 'vert') )
            WhiteImage = WhiteImage';
        end
        ImgSize = size(WhiteImage);
        HPlotSamps = ceil(DispSize_pix/LensletGridModel.HSpacing);
        VPlotSamps = ceil(DispSize_pix/LensletGridModel.VSpacing);
        
        LFFigure;
        clf
        subplot(331);
        imagesc(WhiteImage(1:DispSize_pix,1:DispSize_pix));
        hold on
        colormap gray
        plot(GridCoordsX(1:VPlotSamps,1:HPlotSamps), GridCoordsY(1:VPlotSamps,1:HPlotSamps), 'r.')
        plot(OrthoCoordsX(1:VPlotSamps,1:HPlotSamps), OrthoCoordsY(1:VPlotSamps,1:HPlotSamps), 'b.')
        axis off
        
        subplot(333);
        imagesc(WhiteImage(1:DispSize_pix, ImgSize(2)-DispSize_pix:ImgSize(2)));
        hold on
        colormap gray
        plot(-(ImgSize(2)-DispSize_pix)+1 + GridCoordsX(1:VPlotSamps, end-HPlotSamps:end), GridCoordsY(1:VPlotSamps, end-HPlotSamps:end), 'r.')
        plot(-(ImgSize(2)-DispSize_pix)+1 + OrthoCoordsX(1:VPlotSamps, end-HPlotSamps:end), OrthoCoordsY(1:VPlotSamps, end-HPlotSamps:end), 'b.')
        axis off
        
        CenterStart = (ImgSize-DispSize_pix)/2;
        HCenterStartSamps = floor(CenterStart(2) / LensletGridModel.HSpacing);
        VCenterStartSamps = floor(CenterStart(1) / LensletGridModel.VSpacing);
        subplot(335);
        imagesc(WhiteImage(CenterStart(1):CenterStart(1)+DispSize_pix, CenterStart(2):CenterStart(2)+DispSize_pix));
        hold on
        colormap gray
        plot(-CenterStart(2)+1 + GridCoordsX(VCenterStartSamps + (1:VPlotSamps), HCenterStartSamps + (1:HPlotSamps)), -CenterStart(1)+1 + GridCoordsY(VCenterStartSamps + (1:VPlotSamps), HCenterStartSamps + (1:HPlotSamps)),'r.');
        plot(-CenterStart(2)+1 + OrthoCoordsX(VCenterStartSamps + (1:VPlotSamps), HCenterStartSamps + (1:HPlotSamps)), -CenterStart(1)+1 + OrthoCoordsY(VCenterStartSamps + (1:VPlotSamps), HCenterStartSamps + (1:HPlotSamps)),'b.');
        axis off
        
        subplot(337);
        imagesc(WhiteImage(ImgSize(1)-DispSize_pix:ImgSize(1), 1:DispSize_pix));
        hold on
        colormap gray
        plot(GridCoordsX(end-VPlotSamps:end,1:HPlotSamps), -(ImgSize(1)-DispSize_pix)+1 + GridCoordsY(end-VPlotSamps:end,1:HPlotSamps), 'r.')
        plot(OrthoCoordsX(end-VPlotSamps:end,1:HPlotSamps), -(ImgSize(1)-DispSize_pix)+1 + OrthoCoordsY(end-VPlotSamps:end,1:HPlotSamps), 'b.')
        axis off
        
        subplot(339);
        imagesc(WhiteImage(ImgSize(1)-DispSize_pix:ImgSize(1),ImgSize(2)-DispSize_pix:ImgSize(2)));
        hold on
        colormap gray
        plot(-(ImgSize(2)-DispSize_pix)+1 + GridCoordsX(end-VPlotSamps:end, end-HPlotSamps:end), -(ImgSize(1)-DispSize_pix)+1 + GridCoordsY(end-VPlotSamps:end, end-HPlotSamps:end), 'r.')
        plot(-(ImgSize(2)-DispSize_pix)+1 + OrthoCoordsX(end-VPlotSamps:end, end-HPlotSamps:end), -(ImgSize(1)-DispSize_pix)+1 + OrthoCoordsY(end-VPlotSamps:end, end-HPlotSamps:end), 'b.')
        axis off
        
        truesize % bigger display
        drawnow
        
        %---Optionally save---
        if( FileOptions.SaveResult )
            fprintf('Saving to %s\n', ProcessedWhiteFname);
            CamInfo = WhiteImageInfo(iFile);  
            LFWriteMetadata(ProcessedWhiteFname, LFVar2Struct(GeneratedByInfo, GridModelOptions, CamInfo, LensletGridModel));
        end
    end
end

CamInfo = WhiteImageInfo(CamInfoValid);
%---Optionally save the white file database---
if( FileOptions.SaveResult )
    FileOptions.WhiteImageDatabasePath = fullfile(WhiteImagesPath, FileOptions.WhiteImageDatabasePath);
    fprintf('Saving to %s\n', FileOptions.WhiteImageDatabasePath);
    save(FileOptions.WhiteImageDatabasePath, 'GeneratedByInfo', 'CamInfo');
end

fprintf('Done\n');

end