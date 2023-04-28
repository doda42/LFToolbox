% todo[doc]

function CalOptions = PCSetupCalModel( CameraModel, DistortionModel, CalOptions )

CameraModel = LFDefaultVal('CameraModel', 'PupilCentric');
DistortionModel = LFDefaultVal('DistortionModel', '4DComplex');

switch( CameraModel )
    case 'PupilCentric'
		fprintf('Using pupil centric camera model\n');
        %TODO: change to regular init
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
		CalOptions.Fn_DistortRay = @D2D_DistortRay;
		CalOptions.Fn_UndistortRay = @D2D_UndistortRay;
		CalOptions.Fn_DistortInit = @D2D_Init;
		CalOptions.DistortionModel.ParamsToOpt = 1:3;		
	case '2DWithBias'
		CalOptions.Fn_DistortRay = @D2D_DistortRay;
		CalOptions.Fn_UndistortRay = @D2D_UndistortRay;
		CalOptions.Fn_DistortInit = @D2D_Init;
		CalOptions.DistortionModel.ParamsToOpt = 1:5;
    case '2DRadial'
		CalOptions.Fn_DistortRay = @D2DS_DistortRay;
		CalOptions.Fn_UndistortRay = @D2DS_UndistortRay;
		CalOptions.Fn_DistortInit = @D2D_Init;
		CalOptions.DistortionModel.ParamsToOpt = 1:3;
    case '2DRadCen'
		CalOptions.Fn_DistortRay = @D2DS_DistortRay;
		CalOptions.Fn_UndistortRay = @D2DS_UndistortRay;
		CalOptions.Fn_DistortInit = @D2D_Init;
		CalOptions.DistortionModel.ParamsToOpt = 1:8;
    case '2DRadTanCen'
		CalOptions.Fn_DistortRay = @D2DRT_DistortRay;
		CalOptions.Fn_UndistortRay = @D4D_UndistortRay;
		CalOptions.Fn_DistortInit = @D4D_Init;
		CalOptions.DistortionModel.ParamsToOpt = 1:20;
    case '4DComplex'
		CalOptions.Fn_DistortRay = @D4D_DistortRay;
		CalOptions.Fn_UndistortRay = @D4D_UndistortRay;
		CalOptions.Fn_DistortInit = @D4D_Init;
		CalOptions.DistortionModel.ParamsToOpt = 1:20;
    case '4DComplex_13'
		CalOptions.Fn_DistortRay = @D4DA_DistortRay;
		CalOptions.Fn_UndistortRay = @D4DC_UndistortRay;
		CalOptions.Fn_DistortInit = @D4D_Init;
		CalOptions.DistortionModel.ParamsToOpt = 1:20;
	otherwise
		error('Unrecognised distortion model name');
end