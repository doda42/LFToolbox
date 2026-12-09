% LFTestListFiles.m - List files under a folder, with sizes, for regression comparison
%
% Usage:
%   Listing = LFTestListFiles( Folder )
%
% Returns a cell array of 'relative/path : bytes' strings, sorted, covering every file below
% Folder. Comparing listings shows outputs that are new, missing, renamed, or changed in size.
%
% See also: LFTestRecord

% Copyright (c) 2026 Donald G. Dansereau

function Listing = LFTestListFiles( Folder )

Files = dir( fullfile( Folder, '**', '*' ) );
Files = Files( ~[Files.isdir] );
Listing = cell( length(Files), 1 );
for( i = 1:length(Files) )
    RelPath = fullfile( Files(i).folder, Files(i).name );
    RelPath = RelPath( length(Folder)+2:end );
    RelPath = strrep( RelPath, '\', '/' );
    Listing{i} = sprintf( '%s : %d', RelPath, Files(i).bytes );
end
Listing = sort( Listing );

end
