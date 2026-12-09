% LFTestListFiles.m - List files under a folder, with sizes, for regression comparison
%
% Usage:
%   Listing = LFTestListFiles( Folder )
%   Listing = LFTestListFiles( Folder, NamesOnly )
%
% Returns a cell array of 'relative/path : bytes' strings, sorted, covering every file below
% Folder. Comparing listings shows outputs that are new, missing, renamed, or changed in size.
% With NamesOnly true, sizes are left out; useful for compressed files such as .mat, whose size
% changes with any change to their contents.
%
% See also: LFTestRecord

% Copyright (c) 2026 Donald G. Dansereau

function Listing = LFTestListFiles( Folder, NamesOnly )

if( ~exist('NamesOnly', 'var') || isempty(NamesOnly) )
    NamesOnly = false;
end

% dir reports folders with symbolic links resolved, so take Folder in the same form
Top = dir( Folder );
Folder = Top( strcmp( {Top.name}, '.' ) ).folder;

Files = dir( fullfile( Folder, '**', '*' ) );
Files = Files( ~[Files.isdir] );
Listing = cell( length(Files), 1 );
for( i = 1:length(Files) )
    RelPath = fullfile( Files(i).folder, Files(i).name );
    RelPath = RelPath( length(Folder)+2:end );
    RelPath = strrep( RelPath, '\', '/' );
    if( NamesOnly )
        Listing{i} = RelPath;
    else
        Listing{i} = sprintf( '%s : %d', RelPath, Files(i).bytes );
    end
end
Listing = sort( Listing );

end
