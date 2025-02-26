% PCMatlabPathSetup - convenience function to add to matlab's path
%
% It may be convenient to add this to your startup.m file.

function PCMatlabPathSetup

if (~isdeployed)
	% Find the path to this script, and use it as the base path
	PCToolboxPath = fileparts(mfilename('fullpath'));
	
	fprintf('Adding paths for PC Toolbox ');
	addpath( fullfile(PCToolboxPath) );
	addpath( genpath(fullfile(PCToolboxPath, 'src')) );
    addpath( genpath(fullfile(PCToolboxPath, 'examples')) );
    addpath( genpath(fullfile(PCToolboxPath, 'data')) );
	
	fprintf('%s, done.\n', PCToolboxVersion);
end
