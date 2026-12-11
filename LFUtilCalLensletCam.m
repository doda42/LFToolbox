% LFUtilCalLensletCam - calibrate a lenslet-based light field camera
%
% Usage:
%
%     LFUtilCalLensletCam
%     LFUtilCalLensletCam( [InputImagePath], [CalOptions], [FileOptions] )
%
% All parameters are optional and take on default values as set in the "Defaults" section at the top
% of the implementation. As such, this can be called as a function or run directly by editing the
% code. When calling as a function, pass an empty array "[]" to omit a parameter.
%
% This function recursively crawls through a folder identifying decoded light field images and
% performing a calibration based on those images. It follows the calibration procedure described in:
%
% D. G. Dansereau, O. Pizarro, and S. B. Williams, "Decoding, calibration and rectification for
% lenslet-based plenoptic cameras," in Computer Vision and Pattern Recognition (CVPR), IEEE
% Conference on. IEEE, Jun 2013.
%
% Minor differences from the paper: camera parameters are automatically initialized, so no prior
% knowledge of the camera's parameters is required; the free intrinsic parameters have been reduced
% by two: H(3:4,5) were previously redundant with the camera's extrinsics, and are now automatically
% centered; and the light field indices [i,j,k,l] are 1-based in this implementation, and not
% 0-based as described in the paper.
%
% The calibration produced by this process is saved in a JSON file, by default named 'CalInfo.json',
% in the top-level folder of the calibration images. The calibration includes the camera model,
% CameraModel, with its 5x5 homogeneous intrinsic matrix EstCamIntrinsicsH and distortion
% parameters Distortion; the options naming the camera and distortion models, see LFSetupCalModel;
% and the lenslet grid model formed from the white image used to decode the checkerboard images.
% Taken together, these relate light field indices [i,j,k,l] to spatial rays [s,t,u,v], and can be
% utilized to rectify light fields, as demonstrated in LFUtilDecodeLytroFolder / LFCalRectifyLF.
%
% The input light fields are ideally of a small checkerboard (order mm per square), taken at close
% range, and over a diverse set of poses to maximize the quality of the calibration. The
% checkerboard light field images should be decoded without rectification, and colour correction is
% not required.
%
% Calibration is described in more detail in LFToolbox.pdf, including links to example datasets and
% a walkthrough of a calibration process.
%
% Inputs -- all are optional, see code below for default values :
%
%     InputImagePath : Default '.'; Path to folder containing decoded checkerboard images -- note the
%                 function operates recursively, i.e. it will search sub-folders.
%
%     CalOptions : struct controlling calibration parameters
%          .ExpectedCheckerSize : Number of checkerboard corners, as recognized by the automatic
%                                 corner detector; edge corners are not recognized, so a standard
%                                 8x8-square chess board yields 7x7 corners
%     .ExpectedCheckerSpacing_m : Physical extents of one checkerboard square, in meters
%           .LensletBorderSize : Number of pixels to skip around the edges of lenslets; a low
%                                 value of 1 or 0 is generally appropriate, as invalid pixels are
%                                 automatically skipped
%                  .ShowDisplay : Enables various displays throughout the calibration process
%       .ForceRedoFeatFinding : Forces the corner finding procedure to run, overwriting existing
%                                 results
%                .ForceRedoInit : Forces the parameter initialization step to run, overwriting
%                                 existing results
%                   .OptTolX : Determines when the optimization process terminates. When the
%                              estimted parameter values change by less than this amount, the
%                              optimization terminates. See the Matlab documentation on lsqnonlin,
%                              option `TolX' for more information. The default value of 5e-5 is set
%                              within the LFCalRefine function; a value of 0 means the optimization
%                              never terminates based on this criterion.
%                 .OptTolFun : Similar to OptTolX, except this tolerance deals with the error value.
%                              This corresponds to Matlab's lsqnonlin option `TolFun'. The default
%                              value of 0 is set within the LFCalRefine function, and means the
%                              optimization never terminates based on this criterion.
%             .NumIterations : refinement passes; default set by the camera model: 2 for ThinLens
%                             (without distortion, then adding distortion), 3 for HDirect (without
%                             distortion, adding distortion, refining, as in v0.5), 1 for PupilCentric
%                             (intrinsics and distortion together)
%                     .Fn_* : camera and distortion model functions, set up by LFSetupCalModel. If
%                             not set up, the ThinLens camera model with 2DWithBias distortion is
%                             used. For the v0.5 model call
%                             CalOptions = LFSetupCalModel( 'HDirect', '2DWithBias', CalOptions ) first.
%
%     FileOptions : struct controlling file naming and saving
%               .WorkingPath : By default files are saved alongside input files; specifying an output
%                             path will mirror the folder structure of the input, and save generated
%                             files in that structure, leaving the input untouched
%
%
% Output takes the form of saved checkerboard info and calibration files.
%
% Example :
%
%   LFUtilCalLensletCam('.', ...
%     struct('ExpectedCheckerSize', [8,6], 'ExpectedCheckerSpacing_m', 1e-3*[35.1, 35.0]))
%
%   Run from within the top-level path of a set of decoded calibration images of an 8x6 checkerboard
%   of dimensions 35.1x35.0 mm, will carry out all the stages of a calibration. See the toolbox
%   documentation for a more complete example.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also:  LFSetupCalModel, LFCalFind2DFeats, LFCalRefine, LFUtilEvalCalPoses, LFUtilDecodeLytroFolder,
% LFUtilProcessCalibrations

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% 2026: default camera / distortion model (ThinLens) set up when the caller hasn't; model sets NumIterations;
% v0.5 options accepted with a warning

function LFUtilCalLensletCam( InputImagePath, CalOptions, FileOptions )

%---Tweakables---
InputImagePath = LFDefaultVal('InputImagePath', '.');

FileOptions = LFDefaultField( 'FileOptions', 'WorkingPath', InputImagePath );

CalOptions = LFDefaultVal( 'CalOptions', struct );
CalOptions = V05Options( CalOptions );

CalOptions = LFDefaultField( 'CalOptions', 'ExpectedCheckerSize', [19, 19] );
CalOptions = LFDefaultField( 'CalOptions', 'ExpectedCheckerSpacing_m', [3.61, 3.61] * 1e-3 );
CalOptions = LFDefaultField( 'CalOptions', 'LensletBorderSize', 1 );
CalOptions = LFDefaultField( 'CalOptions', 'ForceRedoFeatFinding', false );
CalOptions = LFDefaultField( 'CalOptions', 'ForceRedoInit', false );
CalOptions = LFDefaultField( 'CalOptions', 'ShowDisplay', true );
CalOptions = LFDefaultField( 'CalOptions', 'CalInfoFname', 'CalInfo.json' );

%---Camera and distortion models: if none set up, default to ThinLens / 2DWithBias---
% Models set their own default NumIterations; this covers any that don't
if( ~isfield( CalOptions, 'Fn_ObsToRay' ) )
	CalOptions = LFSetupCalModel( 'ThinLens', '2DWithBias', CalOptions );
end
CalOptions = LFDefaultField( 'CalOptions', 'NumIterations', 1 );

if( ~isfield(CalOptions, 'CalTarget') )
	CalOptions.CalTarget = LFCalTargetChecker( CalOptions );
end

%---Check for previously started calibration---
ForceRedoInit = CalOptions.ForceRedoInit; % save current ForceRedoInit state
CalInfoFname = fullfile(FileOptions.WorkingPath, CalOptions.CalInfoFname);
if( ~CalOptions.ForceRedoInit && ~CalOptions.ForceRedoFeatFinding && exist(CalInfoFname, 'file') )
	fprintf('---File %s already exists\n   Loading calibration state and options\n', CalInfoFname);
	CalOptions = LFStruct2Var( LFReadMetadata(CalInfoFname), 'CalOptions' );
else
	CalOptions.Iteration = 0;
end
CalOptions.ForceRedoInit = ForceRedoInit; % restore current ForceRedoInit state

%---Step through the calibration phases---
CalOptions = LFCalFind2DFeats( InputImagePath, CalOptions, FileOptions );
CalOptions = LFCalCollectFeatures( FileOptions, CalOptions );
CalOptions = ... 
	feval( CalOptions.Fn_CalInit, FileOptions, CalOptions );

if( CalOptions.ShowDisplay )
	LFFigure(2);
	clf
	LFCalDispEstPoses( FileOptions, CalOptions, [], [0.7,0.7,0.7] );
end

while( CalOptions.Iteration < CalOptions.NumIterations )
	CalOptions.Iteration = CalOptions.Iteration + 1;
	
	tic
	CalOptions = LFCalRefine( FileOptions, CalOptions );
	toc
	
	if( CalOptions.ShowDisplay )
		LFFigure(2);
		LFCalDispEstPoses( FileOptions, CalOptions, [], [0,0.7,0] );
	end
end

%---------------------------------------------------------------------------------------------------
% Options from toolbox v0.5: used where they have a v0.6 equivalent, with a warning either way
function CalOptions = V05Options( CalOptions )
if( isfield( CalOptions, 'ForceRedoCornerFinding' ) )
    warning( 'LFToolbox:MovedOption', ['CalOptions.ForceRedoCornerFinding is now ', ...
        'ForceRedoFeatFinding; using it'] );
    CalOptions = LFDefaultField( 'CalOptions', 'ForceRedoFeatFinding', CalOptions.ForceRedoCornerFinding );
    CalOptions = rmfield( CalOptions, 'ForceRedoCornerFinding' );
end
if( isfield( CalOptions, 'MinSubimageWeight' ) && CalOptions.MinSubimageWeight > 1 )
    warning( 'LFToolbox:MovedOption', ['CalOptions.MinSubimageWeight is now in the range 0-1; ', ...
        'treating %g as the v0.5 scale, 0-2^16'], CalOptions.MinSubimageWeight );
    CalOptions.MinSubimageWeight = CalOptions.MinSubimageWeight / 2^16;
end
if( isfield( CalOptions, 'SaveResult' ) && ~CalOptions.SaveResult )
    warning( 'LFToolbox:MovedOption', 'CalOptions.SaveResult is no longer supported; results are saved' );
end
Ignored = intersect( {'CheckerCornersFnamePattern', 'CheckerInfoFname'}, fieldnames( CalOptions ) );
for( i = 1:length(Ignored) )
    warning( 'LFToolbox:MovedOption', ['CalOptions.%s is ignored: v0.6 finds features again ', ...
        'and saves them with CalOptions.FeatFnamePattern'], Ignored{i} );
end
