% LFTestSha256File.m - SHA-256 checksum of a file
%
% Usage:
%   Hash = LFTestSha256File( Fname )
%
% Reads the file in blocks, so large data archives can be checksummed without loading them whole.
% Used to record exactly which test data a run used.
%
% See also: LFTestRunAll

% Copyright (c) 2026 Donald G. Dansereau

function Hash = LFTestSha256File( Fname )

Md = java.security.MessageDigest.getInstance( 'SHA-256' );
Fid = fopen( Fname, 'r' );
if( Fid < 0 )
    error( 'LFTest:NoFile', 'Cannot open %s', Fname );
end
BlockSize = 64 * 2^20;
while( true )
    Block = fread( Fid, BlockSize, '*uint8' );
    if( isempty(Block) )
        break;
    end
    Md.update( typecast( Block, 'int8' ) );
end
fclose( Fid );
Hash = lower( reshape( dec2hex( typecast( Md.digest(), 'uint8' ), 2 )', 1, [] ) );

end
