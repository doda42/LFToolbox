function h = ddplot3( d, varargin )
if( size(d,1) ~= 3 && size(d,2) == 3 )
	d=d';
end
h = plot3( d(1,:), d(2,:), d(3,:), varargin{:} );

end

