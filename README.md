# Light Field Toolbox for MATLAB

Copyright (c) 2013-2026 Donald G. Dansereau

This is a toolbox for working with light field imagery in MATLAB. Features include loading, visualizing, and filtering light fields, and decoding, calibration, and rectification of lenslet-based imagery.

The most recent release and development versions are here: [https://github.com/doda42/LFToolbox](https://github.com/doda42/LFToolbox).

The complementary LiFF light field feature toolbox is here: [http://dgd.vision/Tools/LiFF](http://dgd.vision/Tools/LiFF)

## Installation and Sample Data
Clone or download and unzip the toolbox into an appropriately named folder, e.g. LFToolbox. Run LFMatlabPathSetup.m. This must be run every time Matlab starts, so consider adding a line to startup.m.

**Refer to LFToolbox.pdf** for detailed installation and usage instructions.

Sample data:

* [LFToolbox v0.5 Sample Pack](http://www-personal.acfr.usyd.edu.au/donald/LFToolbox0.5_Samples.zip)
* [Small Sample Calibration](http://www-personal.acfr.usyd.edu.au/ddan1654/PlenCalSmallExample.zip)
* [Pupil-centric calibration dataset](https://doi.org/10.5281/zenodo.24965324): five Lytro F01 and Illum calibration sets with robot arm poses
* Additional datasets and community links at [dgd.vision](http://dgd.vision/Tools/LFToolbox)

## Help and Feedback

* Post general questions to [the Light Field Vision Forum](https://groups.google.com/forum/#!forum/lightfieldvision)
* Post bug reports and feature requests via [github issues](https://github.com/doda42/LFToolbox/issues)
* You can also email feedback and contributions to Donald.Dansereau+LFToolbox {at} gmail dot com

## What's New
v0.6 highlights:

* Calibration with a choice of camera models: ThinLens, the new default, suits a wider range of cameras including the Lytro Illum; PupilCentric, from Palmer et al. 2026, models the main lens pupils and 4D distortion; HDirect is the v0.5 model
* Calibrations can be checked against independently measured target poses, see LFUtilEvalCalPoses; LFDemoCalibration runs every step on the calibration dataset of Palmer et al. 2026
* Decoding: optional weighted demosaicing and interpolation, better colour and exposure handling, recovery of saturated highlights, hot pixel correction, and barycentric and interpolation-free resampling
* Decoded light fields can be saved as compact 8-bit ESLF files, and processing can write to a separate output folder
* New demos LFDemoCalibration, LFDemoQuickTour, LFDemoDepth and LFDemoParallelViews; new functions LFFiltOverlapAdd, LFWriteGifAnim, LFWriteAnimFrames, LFMapRectifiedToMeasured, LFBuild2DLPF and LFBuild4DLPF

For a complete list, see CHANGELOG.txt.

## AI Assistance
Parts of v0.6 were developed with the help of Claude, an AI coding assistant from Anthropic: the regression test suite, decode and colour fixes, the merge and cleanup of the pupil-centric calibration code, and the calibration pose evaluation. Each change was reviewed by the maintainer before release.

## Compatibility

**Reverse-compatibility**: Code and calibrations written for v0.5 keep working. Options that have moved or been renamed are accepted with a warning, and v0.5 calibrations are converted when they are loaded. Decoded colours match v0.5 by default. See LFToolbox.pdf, "Upgrading from 0.5", for details.

**Matlab**: LFToolbox v0.6 was tested in MATLAB R2025b. Calibration uses the Optimization Toolbox, and checkerboard detection the Computer Vision Toolbox.

**File Formats**: The toolbox can load gantry / array-style folders of images, ESLF files, and raw lenslet-based images.

**Plenoptic 1.0** cameras are supported through decoding, calibration, and rectification of imagery. Functions are most easily applied to Lytro imagery, including the F01 and the Illum. The toolbox can also be applied to other lenslet-based Plenoptic 1.0 cameras, but this is not yet well documented.

**Plenoptic 2.0** cameras are not well supported. Use with some cameras is possible but not well documented. Multi-focal lenslet-based cameras are not well supported.

**Lytro Software**: The toolbox is compatible with files generated using Lytro Desktop 4 and 3, and will load ESLF files generated using the Lytro Power Tools.

## Branch Structure
* tags: keep track of each release
* master: always the most recent release
* develop*, feature*: developing new functionality an upcoming release

Code in development branches is incomplete, use at your own risk.

## Acknowledgements
Parts of the code were taken with permission from the Camera Calibration Toolbox for MATLAB by Jean-Yves Bouguet, with contributions from Pietro Perona and others; and from the JSONlab Toolbox by Qianqian Fang and others. LFFigure was originally by Daniel Eaton. The LFP reader is based in part on Nirav Patel and Doug Kelley's LFP readers. Thanks to Michael Tao for help and samples for decoding Illum imagery.

The pupil-centric camera model, 4D distortion model and pose evaluation in v0.6 are by Doug Palmer. The v0.6 decoding improvements are by Mikael Le Pendu.

## Citing
The appropriate citations for decoding, calibration and rectification, the volumetric focus (hyperfan) filter, and the pupil-centric camera model are:

<pre>@inproceedings{dansereau2013decoding,
 title={Decoding, Calibration and Rectification for lenselet-Based Plenoptic Cameras},
 author={Donald G. Dansereau and Oscar Pizarro and Stefan B. Williams},
 booktitle={Computer Vision and Pattern Recognition (CVPR), IEEE Conference on},
 year={2013},
 month={Jun},
 organization={IEEE}
}</pre>

<pre>@article{dansereau2015linear, 
 title={Linear Volumetric Focus for Light Field Cameras},
 author={Donald G. Dansereau and Oscar Pizarro and Stefan B. Williams},
 journal={ACM Transactions on Graphics (TOG)},
 volume={34},
 number={2},
 month={Feb.},
 year={2015}
}</pre>

<pre>@article{palmer2026principals,
 title={Principals and Pupils of Lenslet-Based Light Field Camera Calibration},
 author={D. W. Palmer and R. Griffiths and D. G. Dansereau},
 journal={IEEE Transactions on Pattern Analysis and Machine Intelligence (TPAMI)},
 volume={48},
 number={8},
 pages={9844--9858},
 year={2026},
 doi={10.1109/TPAMI.2026.3683350}
}</pre>
