% LFTestConfig.m - Settings for the toolbox regression test suite
%
% Usage:
%   Config = LFTestConfig
%   Config = LFTestConfig( Overrides )
%
% Returns the settings used by LFTestRunAll and LFTestGenerateRef. Defaults are set here; local
% settings, e.g. where test data lives on this machine, go in the optional file
% Tests/LFTestLocalConfig.json, which is not under version control. Any field of Overrides
% replaces the corresponding default or local setting.
%
% Example LFTestLocalConfig.json:
%   {
%     "WorkRoot": "/home/me/Data/LFToolboxTests",
%     "SamplePackZip": "/home/me/Data/LFToolbox0.5_Samples.zip",
%     "PaperDataPath": "/home/me/Data/palmer2026principals"
%   }
%
% Fields:
%          .WorkRoot : folder for working copies of data, results and references; default
%                      <tempdir>/LFToolboxTests
%     .SamplePackZip : path to LFToolbox0.5_Samples.zip
%     .PaperDataPath : path to the palmer2026principals dataset; calibration tests are skipped if empty
%     .CalSmallExamplePath : path to the unzipped PlenCalSmallExample, the small calibration example
%                     from the toolbox web page; its tests are skipped if empty
%       .GantryPath  : path to unzipped Stanford gantry light fields; gantry tests skipped if empty
% .LytroArchivePath  : path to a folder of Lytro camera archives (data.C.*); skipped if empty
%        .AddonPaths : cell array of add-on folders to put on the path after the toolbox, e.g. the
%                      PC add-on; each folder's *MatlabPathSetup.m is run if present. Default {}
%         .PaperSets : calibration sets for the PaperCal group, default {} meaning F01-6.5mm, and
%                      B01-16mm at the 'full' level
%      .PaperMethods : methods for the PaperCal group, default {'HD', 'TL', 'PC-RT', 'PC-4D'}
%   .PaperCalOptions : struct of CalOptions fields that override the PaperCal group's settings,
%                      e.g. struct('NumIterations', 1); default struct()
%            .Level  : 'quick' or 'full', default 'full'
%           .Groups  : cell array of group names to run, default all, see LFTestGroups
%       .NumThreads  : maximum computational threads per Matlab process, default 4
% .MaxGroupRestarts  : times a group is restarted, after the test that was running, if its process
%                      is killed (e.g. out of memory); default 20
%        .MatlabCmd  : command used to launch Matlab for each test group, default this Matlab
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFTestRunAll, LFTestGenerateRef, LFTestCompare

% Copyright (c) 2026 Donald G. Dansereau

function Config = LFTestConfig( Overrides )

if( ~exist('Overrides', 'var') || isempty(Overrides) )
    Overrides = struct;
end

TestsPath = fileparts( mfilename('fullpath') );

%---Defaults---
Config.WorkRoot = fullfile( tempdir, 'LFToolboxTests' );
Config.SamplePackZip = '';
Config.PaperDataPath = '';
Config.CalSmallExamplePath = '';
Config.ApplyPatches = true;   % test-only fixes for old versions, see Tests/Patches
Config.AddonPaths = {};
Config.PaperSets = {};
Config.PaperMethods = {'HD', 'TL', 'PC-RT', 'PC-4D'};
Config.PaperCalOptions = struct();
Config.GantryPath = '';
Config.LytroArchivePath = '';
Config.Level = 'full';
Config.Groups = LFTestGroups;
Config.NumThreads = 4;
Config.MaxGroupRestarts = 20;
Config.MatlabCmd = fullfile( matlabroot, 'bin', 'matlab' );
Config.TestsPath = TestsPath;

%---Local settings---
LocalFname = fullfile( TestsPath, 'LFTestLocalConfig.json' );
if( exist( LocalFname, 'file' ) )
    Config = MergeFields( Config, jsondecode( fileread( LocalFname ) ) );
end

%---Caller overrides---
Config = MergeFields( Config, Overrides );

if( ischar( Config.Groups ) )
    Config.Groups = {Config.Groups};
end

end

%---------------------------------------------------------------------------------------------------
function Dest = MergeFields( Dest, Src )
Names = fieldnames( Src );
for( i = 1:length(Names) )
    Dest.(Names{i}) = Src.(Names{i});
end
end
