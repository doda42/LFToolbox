% todo[doc]

function CalOptions = PCSetupCalModel( CameraModel, DistortionModel, CalOptions )

CameraModel = LFDefaultVal('CameraModel', 'PupilCentric');
DistortionModel = LFDefaultVal('DistortionModel', '4DComplex');

switch( CameraModel )
    case 'PupilCentric'
		fprintf('Using pupil centric camera model\n');
		CalOptions.Fn_CalInit = @PC_CalInit;
		CalOptions.Fn_OptParamsInit = @PC_OptParamsInit;
		CalOptions.Fn_ModelToOptParams = @PC_ModelToOptParams;
		CalOptions.Fn_OptParamsToModel = @PC_OptParamsToModel;
		CalOptions.Fn_ObsToRay = @PC_ObsToRay;
		CalOptions.Fn_RayToObs = @PC_RayToObs;
        CalOptions.Fn_DefaultRectCamera = @PC_DefaultRectCamera;
        
	otherwise
		error('Unrecognised camera model name');
end

switch( DistortionModel )
	case '2DNoBias'
        % Legacy H-Direct models only - untested
		CalOptions.Fn_DistortRay = @D2D_DistortRay;
		CalOptions.Fn_UndistortRay = @D2D_UndistortRay;
		CalOptions.Fn_DistortInit = @D2D_Init;
		CalOptions.DistortionModel.ParamsToOpt = 1:3;		
	case '2DWithBias'
        % Legacy H-Direct models only - untested
		CalOptions.Fn_DistortRay = @D2D_DistortRay;
		CalOptions.Fn_UndistortRay = @D2D_UndistortRay;
		CalOptions.Fn_DistortInit = @D2D_Init;
		CalOptions.DistortionModel.ParamsToOpt = 1:5;
    case '2DRadCen'
        % Tested working with PC model
		CalOptions.Fn_DistortRay = @D4D_DistortRay;
		CalOptions.Fn_UndistortRay = @D4D_UndistortRay;
		CalOptions.Fn_DistortInit = @D4D_Init;
		CalOptions.DistortionModel.ParamsToOpt = 1:20;
        CalOptions.DistortionModel.ModelsToOpt = ...
            {'cen','rad'};
    
        
    case '2DRadTanCen'
        % Tested working with PC model
		CalOptions.Fn_DistortRay = @D4D_DistortRay;
		CalOptions.Fn_UndistortRay = @D4D_UndistortRay;
		CalOptions.Fn_DistortInit = @D4D_Init;
		CalOptions.DistortionModel.ParamsToOpt = 1:20;
        CalOptions.DistortionModel.ModelsToOpt = ...
            {'cen','rad','tan'};
    
    case '4DComplex'
        % Tested working with PC model
		CalOptions.Fn_DistortRay = @D4D_DistortRay;
		CalOptions.Fn_UndistortRay = @D4D_UndistortRay;
		CalOptions.Fn_DistortInit = @D4D_Init;
		CalOptions.DistortionModel.ParamsToOpt = 1:20;
        CalOptions.DistortionModel.ModelsToOpt = ...
            {'cen','rad','fc', 'ast','com','sph'};
    
	otherwise
		error('Unrecognised distortion model name');
end