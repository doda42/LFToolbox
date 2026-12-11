% LFRead - load a light field saved as a .mat or ESLF file
%
% Usage:
%     [LF, Metadata] = LFRead( Fname )
%
% Loads light fields saved by LFUtilDecodeLytroFolder in either of its output formats. For .mat
% files Metadata holds the file's other variables, such as LFMetadata and RectOptions; for ESLF files
% it holds the accompanying .json metadata, see LFReadESLF.
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFReadESLF, LFWriteESLF, LFUtilDecodeLytroFolder

% Copyright (c) 2013-2020 Donald G. Dansereau

% todo[refactor]: use this throughout code instead of doing manually

function [LF, Metadata] = LFRead( Fname )

if( strfind( Fname, '.eslf' ) )
	[LF, Metadata] = LFReadESLF( Fname );
elseif( strcmp(Fname(end-length('.mat')+1:end), '.mat') )
	Metadata = load( Fname );
	LF = Metadata.LF;
	Metadata = rmfield(Metadata, 'LF');
else
	error('unknown file format\n');
end