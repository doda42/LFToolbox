% LFDemoCalibration - calibrate a camera from scratch, and evaluate and apply the calibration
%
% Usage:
%     LFDemoCalibration
%
% Runs every step of a calibration on one set of the calibration dataset of [1]: processes the
% white images, decodes the checkerboard images, calibrates, evaluates the calibrated target poses
% against the robot arm poses, and rectifies one image. Set CurSet and CurMethod below to choose the
% calibration set and the camera model; the default is the F01 set with the ThinLens model, which
% takes a few minutes.
%
% Download the dataset from https://doi.org/10.5281/zenodo.24965324, unzip it, and run this from its
% top level, which holds the folders Cameras and RAW. The dataset is left untouched: everything
% generated goes under the folder named by OutputPath below.
%
% Methods, as compared in [1]:
%     'TL'    : ThinLens camera model, the toolbox default
%     'HD'    : HDirect camera model, as in toolbox v0.5
%     'PC-RT' : PupilCentric camera model with radial, tangential and centring distortion
%     'PC-4D' : PupilCentric camera model with the full 4D distortion model
% The PC methods process the white images and decode with the projective lenslet grid model, as
% the PupilCentric model requires; the processed white images and decoded light fields are kept
% separate from those of the other methods. The distortion models are as in [1].
%
% [1] D. W. Palmer, R. Griffiths, D. G. Dansereau, "Principals and Pupils of Lenslet-Based Light
% Field Camera Calibration," IEEE TPAMI, vol. 48, no. 8, pp. 9844-9858, 2026.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFUtilProcessWhiteImages, LFUtilDecodeLytroFolder, LFSetupCalModel, LFUtilCalLensletCam,
% LFUtilEvalCalPoses, LFUtilProcessCalibrations, LFCalDispRectIntrinsics

% Copyright (c) 2013-2020 Donald G. Dansereau
% 2026: runs on the released dataset layout, all four methods of [1], pose evaluation

clearvars

%---Settings---
CurSet = 'F01-6.5mm';     % or 'B01-10mm', 'B01-16mm', 'B01-55mm', 'B01-80mm'
CurMethod = 'TL';         % or 'HD', 'PC-RT', 'PC-4D'
OutputPath = 'Processed';
DemoIntrinsicsControl = true;  % show how to adjust the rectified camera before rectifying

RawSetPath = fullfile( 'RAW', CurSet );
CalOptions = LFReadMetadata( fullfile( RawSetPath, 'CalOptions.json' ) );  % serial, checkerboard

%---Camera model and pipeline---
GridModelOptions = [];
DecodeOptions = [];
switch( CurMethod )
	case 'TL'
		CalOptions = LFSetupCalModel( 'ThinLens', '2DNoBias', CalOptions );
	case 'HD'
		CalOptions = LFSetupCalModel( 'HDirect', '2DNoBias', CalOptions );
	case {'PC-RT', 'PC-4D'}
		% projective lenslet grid model with an exit pupil estimate, and the matching decoder
		GridModelOptions.Fn_GridFitter = 'LFBuildProjLensletGridModel';
		GridModelOptions.Fn_GridBuilder = 'LFBuildProjHexGrid';
		GridModelOptions.XPmethod = 'singleGradient';
		DecodeOptions.Fn_Decode = 'LFDecodeLensletImageProj';
		CalOptions.LensletBorderSize = 2;
		CalOptions.OptTolX = 1e-5;
		if( strcmp( CurMethod, 'PC-RT' ) )
			CalOptions = LFSetupCalModel( 'PupilCentric', '2DRadTanCen', CalOptions );
		else
			CalOptions = LFSetupCalModel( 'PupilCentric', '4DComplex', CalOptions );
		end
	otherwise
		error( 'Unrecognised method %s', CurMethod );
end
if( startsWith( CurMethod, 'PC' ) )
	Pipe = 'PC';
else
	Pipe = 'Std';
end

WhiteProcPath = fullfile( OutputPath, ['Cameras_', Pipe] );
DecodedPath = fullfile( OutputPath, ['Decoded_', Pipe], CurSet );
CalPath = fullfile( OutputPath, ['Cal_', CurMethod], CurSet );
RectPath = fullfile( OutputPath, ['Rectified_', CurMethod], CurSet );

%---Process white images---
LFUtilProcessWhiteImages( 'Cameras', struct( 'OutputPath', WhiteProcPath ), GridModelOptions );

%---Decode the checkerboard images, without colour correction or rectification---
DecodeOptions.WhiteImageDatabasePath = WhiteProcPath;
FileOptionsDecode.OutputPrecision = 'uint8';
FileOptionsDecode.OutputPath = DecodedPath;
LFUtilDecodeLytroFolder( RawSetPath, FileOptionsDecode, DecodeOptions );

%---Calibrate---
LFUtilCalLensletCam( DecodedPath, CalOptions, struct( 'WorkingPath', CalPath ) );

%---Evaluate the calibrated target poses against the robot arm poses---
FileOptionsEval.PosesFname = fullfile( pwd, RawSetPath, 'CalPoses.json' );
FileOptionsEval.MountingFname = fullfile( pwd, RawSetPath, 'TargetMounting.json' );
PoseErr = LFUtilEvalCalPoses( CalPath, [], FileOptionsEval );
fprintf( '%s %s: leave-one-out mean translation error %.2f mm, rotation error %.2f deg\n', ...
	CurSet, CurMethod, 1e3 * PoseErr.LeaveOneOut.Stats.TransErr_m.Mean, ...
	PoseErr.LeaveOneOut.Stats.RotErr_deg.Mean );

%---Rectify one image---
LFUtilProcessCalibrations( CalPath );
RectOptions.CalibrationDatabasePath = CalPath;

% copy the first decoded image to the rectified folder, so it isn't decoded again
DecodedFiles = LFFindFilesRecursive( DecodedPath, {'*__Decoded.mat'} );
TestFile = DecodedFiles{1};
if( ~exist( RectPath, 'dir' ) )
	mkdir( RectPath );
end
copyfile( fullfile( DecodedPath, TestFile ), RectPath );

if( DemoIntrinsicsControl )
	load( fullfile( DecodedPath, TestFile ), 'LF', 'LFMetadata' );

	% the default rectified camera and its sampling pattern
	LFFigure(10);
	RectOptions = LFCalDispRectIntrinsics( LF, LFMetadata, RectOptions );

	% widen the rectified camera to cover a larger range of u,v, then recentre it
	H = RectOptions.RectCameraModel.EstCamIntrinsicsH;
	H(3,3) = 1.1 * H(3,3);
	H(4,4) = 1.1 * H(4,4);
	RectOptions.RectCameraModel.EstCamIntrinsicsH = LFRecenterIntrinsics( H, size(LF) );

	% the adjusted sampling pattern
	LFFigure(11);
	LFCalDispRectIntrinsics( LF, LFMetadata, RectOptions );
	clear LF LFMetadata H
end

FileOptionsRect = FileOptionsDecode;
FileOptionsRect.OutputPath = RectPath;
DecodeOptions.OptionalTasks = 'Rectify';
RawName = regexprep( TestFile, '__Decoded\.mat$', '' );
RawFile = LFFindFilesRecursive( RawSetPath, {[RawName, '.lfr'], [RawName, '.LFR']} );
LFFigure(3);
LFUtilDecodeLytroFolder( fullfile( RawSetPath, RawFile{1} ), FileOptionsRect, DecodeOptions, RectOptions );

% view the result
load( fullfile( RectPath, TestFile ), 'LF' );
LFDispMousePan( LF );
