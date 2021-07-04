% - plots a cal target frame specified by a homogeneous transform and cal options struct
%
%
% Arguments:
%    T     - 4x4 homogeneous transform


function ddPlotTarget( T, CalOptions, Color )

Color = LFDefaultVal('Color','b');

BoardExtents = CalOptions.ExpectedCheckerSize .* CalOptions.ExpectedCheckerSpacing_m;
Corners = [0,0; BoardExtents(1),0; BoardExtents(1),BoardExtents(2); 0,BoardExtents(2)]';
Corners(3,:) = 0;
Corners(4,:) = 1;
Corners = T*Corners;
Corners = Corners(1:3,:);
Corners(:,5) = Corners(:,1);

% h=patch(Corners(1,:),Corners(2,:),Corners(3,:), Color);%, 'FaceAlpha',0.5) % too slow

ddplot3(Corners,Color, 'linewidth',1);
