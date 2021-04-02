% Shows how to display epipolar plane images of sampling patterns
% in: 
%      H: intrinsic matrix
%      DistortionFunction:  handle to a function that maps a 4D ray to a distorted 4D ray,
%                           see DispTestDistortionModel for example
%
% Example usage:
%   DispSamplingPattern( EstCamIntrinsicsH, @DispTestDistortionModel )

function DispSamplingPattern(NormTerm, H, H2, CalOptions)

%--- TODO : make parameters / set defaults ---

% Generally we want to set D_Disp to the focus depth of the camera
% The intrinsic model currently coming out of testIntrinsicsPC seems to correspond to a camera 
% focused at a very short distance
FL = CalOptions.PreviousRealIntrinsics(12);
BFL = CalOptions.PreviousRealIntrinsics(10);
D_Disp = abs((FL*BFL)/(BFL-FL));
% D=1;

iMax = 15;
jMax = 15;
kMax = 541;
lMax = 433;

EstCamDistortionV = CalOptions.PreviousCamDistortion;
%---fix j,l at center---
j = (jMax-1)/2+1;
l = (lMax-1)/2+1;
% For distortion check edges
j = 1;
l = 1;

% convert position, direction to s,t,u,v
H_toAbs = [ ...
	1,0,    0,0,     0;  ...
	0,1,    0,0,     0;  ...
	1,0,    D_Disp,0,         0;  ...
	0,1,    0,D_Disp,         0;  ...
	0,0,    0,0,         1];

% ---draw outline of entire EPI slice---
LFFigure;
cla
hold on
grid on
xlabel('u');
ylabel('s');

% draw top, bottom lines (max s, min s)
for( i=[1,iMax] )
	for( k=linspace(1,kMax,100) )
		CurCheckerObs_Ray = H * [i,j,k,l,1]';
        CurCheckerObs_MLA = H2 * [i,j,k,l,1]';
        Ray = MOD_LFapplyDistortionModel2(NormTerm,EstCamDistortionV,CurCheckerObs_Ray, CurCheckerObs_MLA );
        Ray = H_toAbs * Ray;
		plot(Ray(3), Ray(1), 'r.');
	end
end
% draw left, right lines (max u, min u), and tracers along u
for( i=linspace(1,iMax,100) )
	for( k=linspace(1,kMax, 11) )
		CurCheckerObs_Ray = H * [i,j,k,l,1]';
        CurCheckerObs_MLA = H2 * [i,j,k,l,1]';
        Ray = MOD_LFapplyDistortionModel2(NormTerm,EstCamDistortionV,CurCheckerObs_Ray, CurCheckerObs_MLA );
        Ray = H_toAbs * Ray;
		plot(Ray(3), Ray(1), 'r.');
	end
end
title('EPI slice extents, with sparse tracers along u');

%---draw a subset near center of horizontal epi slice---
% one sample per pixel
LFFigure;
cla
hold on
grid on
xlabel('u');
ylabel('s');

kCent = (kMax-1)/2+1;
for( i=1:iMax )
	for( k=kCent-5:kCent+5 )
		CurCheckerObs_Ray = H * [i,j,k,l,1]';
        CurCheckerObs_MLA = H2 * [i,j,k,l,1]';
        Ray = MOD_LFapplyDistortionModel2(NormTerm,EstCamDistortionV,CurCheckerObs_Ray, CurCheckerObs_MLA );
        Ray = H_toAbs * Ray;
		plot(Ray(3), Ray(1), '.');
	end
end
title('one sample per pixel, center of u range');


%---draw a subset near edge of horizontal epi slice---
% one sample per pixel
LFFigure;
cla
hold on
grid on
xlabel('u');
ylabel('s');

for( i=1:iMax )
	for( k=1:11 )
		CurCheckerObs_Ray = H * [i,j,k,l,1]';
        CurCheckerObs_MLA = H2 * [i,j,k,l,1]';
        Ray = MOD_LFapplyDistortionModel2(NormTerm,EstCamDistortionV,CurCheckerObs_Ray, CurCheckerObs_MLA );
        Ray = H_toAbs * Ray;
		plot(Ray(3), Ray(1), '.');
	end
end
title('one sample per pixel, edge of u range');

%---draw a subset near center of horizontal epi slice---
% detailed, i.e. multi-samples per pixel
LFFigure;
cla
hold on
grid on
xlabel('u');
ylabel('s');

Subdivisions = 4;

kCent = round((kMax-1)/2+1);
for( i = 1:iMax )
	for( k = kCent-5:kCent+5 )
		% pick colours that form bands for easier interpretation
		PixHue = mod( (i+33*k)*1111, 127 ) + 128*mod( i,2 );
		PixVal = 150 + (256-150) * mod( k, 2 );
		PixSat = 127 + 128 * mod( k, 2 );
		Col = squeeze(hsv2rgb( PixHue/255, PixSat/255, PixVal/255 ));
		Col = min(1,Col);

		%---draw pixel guts---
		for( iSub = linspace(-0.5 + 1/Subdivisions/2, 0.5 - 1/Subdivisions/2, Subdivisions) )
			for( kSub = linspace(-0.5 + 1/Subdivisions/2, 0.5 - 1/Subdivisions/2, Subdivisions) )
				CurCheckerObs_Ray = H * [i+iSub,j,k+kSub,l,1]';
                CurCheckerObs_MLA = H2 * [i+iSub,j,k+kSub,l,1]';
                Ray = MOD_LFapplyDistortionModel2(NormTerm,EstCamDistortionV,CurCheckerObs_Ray, CurCheckerObs_MLA );
                Ray = H_toAbs * Ray;
				plot(Ray(3), Ray(1), '.', 'Color', Col);
			end
		end

		% put a point at center of pixel also
		CurCheckerObs_Ray = H * [i,j,k,l,1]';
        CurCheckerObs_MLA = H2 * [i,j,k,l,1]';
        Ray = MOD_LFapplyDistortionModel2(NormTerm,EstCamDistortionV,CurCheckerObs_Ray, CurCheckerObs_MLA );
        Ray = H_toAbs * Ray;
		plot(Ray(3), Ray(1), '.', 'Color', Col);
    end
    title('multiple samples per pixel, center of u range');

end




