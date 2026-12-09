% LFTestSyntheticLF.m - A small, deterministic light field for filter and display tests
%
% Usage:
%   LF = LFTestSyntheticLF
%   LF = LFTestSyntheticLF( LFSize )
%
% Builds a light field of two textured planes at different depths plus a little noise, from a
% fixed random seed, so it is identical on every run and every machine. Using it rather than a
% decoded light field means changes to decoding cannot show up as differences in filter tests.
% Default size [9, 9, 64, 80, 3], [t, s, v, u, colour], values in [0, 1], class double.
%
% See also: LFTestGroupFilters

% Copyright (c) 2026 Donald G. Dansereau

function LF = LFTestSyntheticLF( LFSize )

if( ~exist('LFSize', 'var') || isempty(LFSize) )
    LFSize = [9, 9, 64, 80, 3];
end

Stream = RandStream( 'mt19937ar', 'Seed', 42 );
TexSize = LFSize(3:4) + 2*LFSize(1:2);
TexNear = imgaussfilt( rand( Stream, [TexSize, LFSize(5)] ), 1 );
TexFar = imgaussfilt( rand( Stream, [TexSize, LFSize(5)] ), 2 );
Noise = 0.01 * randn( Stream, LFSize );

TCent = (LFSize(1)+1)/2;
SCent = (LFSize(2)+1)/2;
SlopeNear = 1;    % pixels of u,v shift per s,t step
SlopeFar = -0.5;
[vv, uu] = ndgrid( 1:LFSize(3), 1:LFSize(4) );
LF = zeros( LFSize );
Mask = (uu > LFSize(4)/2);  % near plane covers the right half
for( t = 1:LFSize(1) )
    for( s = 1:LFSize(2) )
        for( c = 1:LFSize(5) )
            Near = interp2( TexNear(:,:,c), uu + LFSize(2) + SlopeNear*(s-SCent), vv + LFSize(1) + SlopeNear*(t-TCent), 'linear', 0 );
            Far = interp2( TexFar(:,:,c), uu + LFSize(2) + SlopeFar*(s-SCent), vv + LFSize(1) + SlopeFar*(t-TCent), 'linear', 0 );
            LF(t,s,:,:,c) = reshape( Mask.*Near + (~Mask).*Far, [1,1,LFSize(3:4)] );
        end
    end
end
LF = min( 1, max( 0, LF + Noise ) );

end
