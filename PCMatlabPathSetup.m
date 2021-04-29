% PCMatlabPathSetup - convenience function to add to matlab's path
%
% It may be convenient to add this to your startup.m file.

function PCMatlabPathSetup

if (~isdeployed)
	% Find the path to this script, and use it as the base path
	PCToolboxPath = fileparts(mfilename('fullpath'));
	
	fprintf('Adding paths for PC Toolbox ');
	addpath( fullfile(PCToolboxPath) );
	addpath( genpath(fullfile(PCToolboxPath, 'SupportFunctions')) );
	
	fprintf('%s, done.\n', PCToolboxVersion);
end
