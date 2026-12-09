% LFTestLinkTree.m - Make a working copy of a data folder, linking large files instead of copying
%
% Usage:
%   LFTestLinkTree( SrcPath, DestPath )
%   LFTestLinkTree( SrcPath, DestPath, LinkExtensions )
%
% Recreates the folder structure of SrcPath under DestPath. Files whose extension is in
% LinkExtensions (default: raw light field and image data, .raw .lfp .lfr .jpg, any case) become
% symbolic links to the originals; all other files, e.g. metadata .json and .txt files, are copied.
%
% The toolbox writes outputs next to its inputs and overwrites some of them (e.g. *.grid.json,
% CalInfo.json), so those must be real copies: writing to a symlink would write through to the
% original data. Large inputs are only ever read, so linking them saves space and time. Making the
% source folder read-only (as LFTestRunAll does) turns any accidental write through a link into an
% error instead of silent corruption.
%
% Where symbolic links aren't available (Windows), files are copied.
%
% See also: LFTestRunAll

% Copyright (c) 2026 Donald G. Dansereau

function LFTestLinkTree( SrcPath, DestPath, LinkExtensions )

if( ~exist('LinkExtensions', 'var') || isempty(LinkExtensions) )
    LinkExtensions = {'.raw', '.lfp', '.lfr', '.jpg'};
end
CanLink = isunix;

% dir reports folders with symbolic links resolved, so take SrcPath in the same form
Top = dir( SrcPath );
SrcPath = Top( strcmp( {Top.name}, '.' ) ).folder;

Files = dir( fullfile( SrcPath, '**', '*' ) );
Files = Files( ~[Files.isdir] );
for( i = 1:length(Files) )
    Src = fullfile( Files(i).folder, Files(i).name );
    Rel = Src( length(SrcPath)+2:end );
    Dest = fullfile( DestPath, Rel );
    DestFolder = fileparts( Dest );
    if( ~exist( DestFolder, 'dir' ) )
        mkdir( DestFolder );
    end
    [~, ~, Ext] = fileparts( Files(i).name );
    if( CanLink && any( strcmpi( Ext, LinkExtensions ) ) )
        Status = system( sprintf( 'ln -s "%s" "%s"', Src, Dest ) );
        if( Status ~= 0 )
            error( 'LFTest:Link', 'Failed to link %s', Src );
        end
    else
        copyfile( Src, Dest );
        fileattrib( Dest, '+w' );  % copies of read-only originals must be writable
    end
end

end
