% todo[doc]
% todo : turn this into a per-model function, e.g. TL_SetupCal, HD_SetupCal, etc for extensibility

function CalOptions = LFSetupCalModel( CameraModel, DistortionModel, CalOptions )

CameraModel = LFDefaultVal('CameraModel', 'HDirect');
DistortionModel = LFDefaultVal('DistortionModel', '2DWithBias');

switch( CameraModel )
	case 'ThinLens'
		fprintf('Using thin lens camera model\n');
		CalOptions.Fn_CalInit = @TL_CalInit;
		CalOptions.Fn_OptParamsInit = @TL_OptParamsInit;
		CalOptions.Fn_ModelToOptParams = @TL_ModelToOptParams;
		CalOptions.Fn_OptParamsToModel = @TL_OptParamsToModel;
		CalOptions.Fn_ObsToRay = @TL_ObsToRay;
		CalOptions.Fn_RayToObs = @TL_RayToObs;
		CalOptions.Fn_DefaultRectCamera = @TL_DefaultRectCamera;
		% without distortion, then adding distortion
		CalOptions = LFDefaultField( 'CalOptions', 'NumIterations', 2 );

	case 'HDirect'
		fprintf('Using direct intrinsic matrix H camera model\n');
		CalOptions.Fn_CalInit = @HD_CalInit;
		CalOptions.Fn_OptParamsInit = @HD_OptParamsInit;
		CalOptions.Fn_ModelToOptParams = @HD_ModelToOptParams;
		CalOptions.Fn_OptParamsToModel = @HD_OptParamsToModel;
		CalOptions.Fn_ObsToRay = @HD_ObsToRay;
		CalOptions.Fn_RayToObs = @HD_RayToObs;
		CalOptions.Fn_DefaultRectCamera = @HD_DefaultRectCamera;
		% as in v0.5: without distortion, then adding distortion, then a final refinement
		CalOptions = LFDefaultField( 'CalOptions', 'NumIterations', 3 );

	case 'PupilCentric'
		% Palmer, Griffiths, Dansereau, "Principals and Pupils", TPAMI 2026; needs white images processed
		% with LFBuildProjLensletGridModel and light fields decoded with LFDecodeLensletImageProj
		fprintf('Using pupil centric camera model\n');
		CalOptions.Fn_CalInit = @PC_CalInit;
		CalOptions.Fn_OptParamsInit = @PC_OptParamsInit;
		CalOptions.Fn_ModelToOptParams = @PC_ModelToOptParams;
		CalOptions.Fn_OptParamsToModel = @PC_OptParamsToModel;
		CalOptions.Fn_ObsToRay = @PC_ObsToRay;
		CalOptions.Fn_RayToObs = @PC_RayToObs;
		CalOptions.Fn_DefaultRectCamera = @PC_DefaultRectCamera;
		% one pass fitting intrinsics and distortion together; fitting the intrinsics first leaves the
		% 4D distortion model stuck in a poor solution on some sets
		CalOptions = LFDefaultField( 'CalOptions', 'NumIterations', 1 );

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

	% 4D distortion models, for the PupilCentric camera model. Distortion vector layout, see
	% D4D_ApplyDistortion: centring 1:4, radial 5:7, tangential 8:12, field curvature 13:15,
	% astigmatism 16, coma 17:18, spherical 19:20. Only the terms in use are optimised.
	case '2DRadCen'
		CalOptions.Fn_DistortRay = @D4D_DistortRay;
		CalOptions.Fn_UndistortRay = @D4D_UndistortRay;
		CalOptions.Fn_DistortInit = @D2D_Init;
		CalOptions.DistortionModel.ParamsToOpt = 1:7;
		CalOptions.DistortionModel.ModelsToOpt = {'cen','rad'};
	case '2DRadTanCen'
		CalOptions.Fn_DistortRay = @D4D_DistortRay;
		CalOptions.Fn_UndistortRay = @D4D_UndistortRay;
		CalOptions.Fn_DistortInit = @D2D_Init;
		CalOptions.DistortionModel.ParamsToOpt = 1:12;
		CalOptions.DistortionModel.ModelsToOpt = {'cen','rad','tan'};
	case '4DComplex'
		CalOptions.Fn_DistortRay = @D4D_DistortRay;
		CalOptions.Fn_UndistortRay = @D4D_UndistortRay;
		CalOptions.Fn_DistortInit = @D2D_Init;
		CalOptions.DistortionModel.ParamsToOpt = [1:7, 13:20];
		CalOptions.DistortionModel.ModelsToOpt = {'cen','rad','fc','ast','com','sph'};

	otherwise
		error('Unrecognised distortion model name');
end
