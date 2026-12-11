% LFCheckerFixOrient - put the corners of a square checkerboard in a consistent order
%
% Usage:
%     CurChecker = LFCheckerFixOrient( CurChecker, CalOptions )
%
% Called by LFCalFind2DFeats. Corners from a square checkerboard can be returned by the detector
% starting from any of its four corners. This function reorders them to start at the top left,
% assuming the board is rotated by less than 45 degrees in the image. Rectangular patterns are
% returned unchanged, as the detector's order is taken to be correct for them.
%
% Inputs:
%
%     CurChecker : 2 x N list of detected corner positions, N = prod(CalOptions.ExpectedCheckerSize)
%
%     CalOptions : struct of calibration options
%         .ExpectedCheckerSize : number of corners in each direction
%
% Outputs:
%
%     CurChecker : the corners, reordered to start at the top left
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFCalFind2DFeats, LFUtilCalLensletCam

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% 2026: help header

function CurChecker = LFCheckerFixOrient( CurChecker, CalOptions )
assert(size(CurChecker,1) == 2);

% Fix orientation for square checkerboard patterns
% the tradeoff is that 45-degree rotations or greater of square patterns are not well supported
% note we're assuming order from the detector is always correct for rectangular patterns

SquarePattern = CalOptions.ExpectedCheckerSize(1) == CalOptions.ExpectedCheckerSize(2);
if( SquarePattern )
	
	Centroid = mean( CurChecker,2 );
	IsTopRight = (CurChecker(1,1) > Centroid(1) && CurChecker(2,1) < Centroid(2));
	IsBotLeft = (CurChecker(1,1) < Centroid(1) && CurChecker(2,1) > Centroid(2));
	IsBotRight = all(CurChecker(:,1) > Centroid);
	
	if( IsTopRight )
		CurChecker = reshape(CurChecker, [2, CalOptions.ExpectedCheckerSize]);
		CurChecker = CurChecker(:, end:-1:1, :);
		CurChecker = permute(CurChecker, [1,3,2]);
		CurChecker = reshape(CurChecker, 2, []);
	elseif( IsBotLeft )
		CurChecker = reshape(CurChecker, [2, CalOptions.ExpectedCheckerSize]);
		CurChecker = CurChecker(:, :, end:-1:1);
		CurChecker = permute(CurChecker, [1,3,2]);
		CurChecker = reshape(CurChecker, 2, []);
	elseif( IsBotRight )
		CurChecker = reshape(CurChecker, [2, CalOptions.ExpectedCheckerSize]);
		CurChecker = CurChecker(:, end:-1:1, end:-1:1);
		CurChecker = reshape(CurChecker, 2, []);
	end
	
	IsTopLeft = all(CurChecker(:,1) < Centroid);
	assert( IsTopLeft, 'Error: unexpected point order from detectCheckerboardPoints' );
end
