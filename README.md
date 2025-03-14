This is the PC calibration model as an add-on to the LF toolbox
Developed with the feature_ModularCal branch of the toolbox, presently under development

# Installation

### 1. Clone LFToolbox repo

> git clone --single-branch --branch feature_ModularCal https://github.com/doda42/LFToolbox.git

### 2. Clone LFToolbox2021 repo
> git clone --single-branch --branch for_merge https://github.com/dougmatic2000/LFToolbox2021.git

> cd LFToolbox2021

### 3. Download test dataset
Run this script from bash terminal in ...\LFToolbox2021 directory.
>chmod +x runme.sh  
>./runme.sh'''

This will download test dataset and camera metadata from ACFR Google Drive (public) and extract folder structure to current location.

## Using example scripts


In MATLAB (tested 2024b), first add MATLAB paths:

> run PCMatlabPathSetup.m

Run example scripts in order:

    1. ProcessWhiteImage.m  
    2. DecodeRawImage.m  
    3. CalibrateCamera.m  
    4. RectifyImage.m  

Each script runs example dataset and runs calibration 'Cal_PC4D' using 'PupilCentric' camera model and '4DComplex' distortion model. This can be modified to run a variety of calibrations, see file header docs for details. 


To visualise results of calibration, run:  

    VisualiseCalibration.m

Users may modify script to select from calibrations visualisations to view, options:

    'STError' - Shows calibration RMSE across s,t plane   
    'Pose' - Calculates absolute and relative poses between Camera and Robot target using pose files from UR-5 robot arm.  
    'Phase' - Shows sampling patterns in (s,u) and (t,v) epipolar slices.   
    'PCcam' - Displays estimated optical configuration and ray traced sampling of camera.  
    'ReProj' - Shows the reprojection error over undistortion iterations used in rectification.  







