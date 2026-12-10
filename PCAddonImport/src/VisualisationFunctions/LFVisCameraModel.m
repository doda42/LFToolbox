%todo: doc
function CalVisOptions = LFVisCameraModel(CalVisOptions,CameraModel,CalOptions)
%% Set up camera model and transfer matrices
% NOTE: The code in this section should be identical to
% X_PhysicalParamsToIntrins.m modular calibration function

% DEV NOTE: How can we make this work for different camera models?

       
% Set flag for removing vignetted rays
vignette = 0;
%---
% Extract variables from struct for convenience
[Fsx, Fsy, Fux, Fuy, Csx, Csy, Cux, Cuy, Du, Dm, Fm, XPz, XPgradH, XPgradV, LFSize, ResampRate] = ...
	LFStruct2Var( CameraModel.PhysicalParams, 'Fsx','Fsy','Fux','Fuy','Csx','Csy','Cux','Cuy','Du','Dm','Fm','XPz','XPgradH','XPgradV', 'LFSize','ResampRate' );
%---
% TODO: Incorporate the resampling rate. At present, Fuy is already
% modified through sample rate.

% resampling during the decode has changed the effective sample rates, correct here
% Fsx = Fsx * ResampRate(1);
% Fsy = Fsy * ResampRate(2);
% Fux = Fux * ResampRate(3);
% Fuy = Fuy * ResampRate(4);

% Absolute position of entrance and exit pupils wrt sensor z = 0

% Distance to UV plane from ST (EP)
D = 1;
% Calculate H2 - XP distance
Ax = XPz - Dm; 

Fvec = Fm * sign(Ax); % XP is always seen through lens system, this handles CS changes by making Fm a vector

% Calculate H1 - EP distance
An = (Ax * Fvec)/(Ax + Fvec + eps); 

% Exit pupil gradient in px/mm (dJ/dL)
Mx = Fux/(XPgradH * Fsx);
My = Fuy/(XPgradV * Fsy);

% LF sizes
iMax = LFSize(2);
jMax = LFSize(1);
kMax = LFSize(4);
lMax = LFSize(3);

% Calculates f# of Image space, assumes full sensor coverage, 
nMu = Du/(1/Fux);
% Calculate pupil magnification
Mp = Ax/An;
% Absolute position of principal planes wrt sensor z = 0
H2 = Du + Dm;
H1 = H2; 

% Absolute position of entrance and exit pupils wrt sensor z = 0
EPz = H1 + An; % Position of system EP
XPz = H2 + Ax; % Position of system XP
% Determine system EP and XP size from f-number matching (For checking)
XPd = (Dm + Ax)/nMu;
EPd = XPd / Mp;
% Determine position of focal plane from H1
FPlz = H1 + abs((Fm*Dm)/(Dm-Fm));

% Save camera physical dimensions EP = Z0
CalVisOptions.FPl_Z = FPlz-EPz;
CalVisOptions.EP_Z = 0;
CalVisOptions.EP_Dia = EPd;
CalVisOptions.XP_Z = XPz-EPz;
CalVisOptions.XP_Dia = XPd;
CalVisOptions.H1 = H1-EPz;





% Pixel order on sensor is flipped in both x and y relative to our s,t and u,v coordinate systems
H_sensor_orientation = [...
	-1,     0,      0,      0,      LFSize(2)+1;
	0,     -1,      0,      0,      LFSize(1)+1;
	0,      0,     -1,      0,      LFSize(4)+1;
	0,      0,      0,     -1,      LFSize(3)+1;
	0,      0,      0,      0,      1;];

% Relative pixel coordinates (i,j) and lenslet centres (k,l) in pixels -> meters
H_abs_to_phi = [ ...
	1/Fsx,  0,      1/Fux,  0,        -Csx/Fsx - Cux/Fux;   ...
	0,      1/Fsy,  0,      1/Fuy,    -Csy/Fsy - Cuy/Fuy;   ...
	0,      0,      1/Fux,  0,        -Cux/Fux;  ...
	0,      0,      0,      1/Fuy,    -Cuy/Fuy;  ...
	0,      0,      0,      0,        1 ];

% Matrix adds a dI/dK, dJ/dL term to simulate projection under
% lenslets. 
H_project = [...
    1,      0,      Mx,      0,        0;   ... % i
    0,      1,      0,      My,        0;   ... % j        
    0,      0,      1,      0,        0;  ... % k
    0,      0,      0,      1,        0;  ... % l
    0,      0,      0,      0,        1 ];

% Matrix converts 2 plane image space (i',j',k',l') to spatial - angular
% image space (x,y,theta,gamma). Angles stored as gradients (dx/dz, dy/dz)

H_phi_to_rel = [ ...
	1,0,        0,0,     0;   ...
	0,1,        0,0,     0;   ...
	-1/Du,0,    1/Du,0,  0;   ...
	0,-1/Du,    0,1/Du,  0;   ...
	0,0,        0,0,     1];

% Propagate rays to system XP plane (distant for telecentric systems)
H_rel_to_XP = [ ...
    1,0,    XPz + Du,0,          0;  ...
    0,1,    0,XPz + Du,          0;  ...
    0,0,    1,0,            0;  ...
    0,0,    0,1,            0;  ...
    0,0,    0,0,            1];

% Refraction through Pupil centric lens system and propagation to H1 /H2 
H_XP_to_H1 = [ ...
    1,          0,        -Ax,      0,           0;  ...
    0,          1,        0,         -Ax,      0;  ...
    -1/Fm,     0,        Ax/(An + eps),   0,                      0;  ...
    0,          -1/Fm,   0,         Ax/(An + eps),   0;  ...
    0,          0,        0,        0,            1];
% Propagate to Entrance Pupil (s,t plane)
H_H2_to_EP = [ ...
        1,0,    An,0,          0;  ...
        0,1,    0,An,          0;  ...
        0,0,    1,0,            0;  ...
        0,0,    0,1,            0;  ...
        0,0,    0,0,            1];

% Propagate to UV plane
H_STtoUV = [ ...
	1,0,    D,0,     0;  ...
	0,1,    0,D,     0;  ...
	0,0,    1,0,         0;  ...
	0,0,    0,1,         0;  ...
	0,0,    0,0,         1];

% Find maximum size of pupil and MLA
MaxSizeEP = CameraModel.EstCamIntrinsicsH * [LFSize(2),LFSize(1),LFSize(4),LFSize(3),1]';
MaxSizeMLA = CameraModel.EstInterIntrinsicsH * [1,1,1,1,1]';
CameraModel.NormTerm = abs([MaxSizeEP(1),MaxSizeEP(2),MaxSizeMLA(1),MaxSizeMLA(2)]);


%% Visualise sampling pattern

f1 = figure;

hold on
axis equal
title('Image space')
% Plot XP
L11 = line([XPz,XPz],[-2* XPd -XPd/2],'LineWidth',5, 'Color', 'r');
line([XPz,XPz],[XPd/2 2* XPd],'LineWidth',5, 'Color', 'r');
% Plot refractive plane H1,H2
L31 = line([H1,H1],[XPd -XPd],'LineStyle','--','LineWidth',1, 'Color', 'k');

% xlim manual
% xlim([0 1.1*(EPz)]);

f2 = figure;
hold on
axis equal
title('Object space')
xlim manual
xlim([0, 3*(XPz-Ax + Fm)]);
% Plot centreline
line(xlim,[0 0],'Color','k');
% Plot focal distance of lens
plot(H1 + Fm,0,'ko', 'MarkerSize', 10);


% Plot EP
L12 = line([EPz,EPz],[-2* EPd -EPd/2],'LineWidth',5, 'Color', 'b');
line([EPz,EPz],[EPd/2 2* EPd],'LineWidth',5, 'Color', 'b');
% Plot XP
L22 = line([XPz,XPz],[-2* XPd -XPd/2],'LineWidth',5, 'Color', 'r');
line([XPz,XPz],[XPd/2 2* XPd],'LineWidth',5, 'Color', 'r');
% Plot refractive plane H1,H2
L32 = line([H1,H1],[XPd -XPd],'LineStyle','--','LineWidth',1, 'Color', 'k');
% Plot focal plane
L42 = line([FPlz,FPlz],[XPd -XPd],'LineStyle','-.','LineWidth',2, 'Color', 'k');



f3 = figure;
hold on
axis equal
title('Camera system')
% Plot centreline
line([-10,1.5],[0 0],'Color','k');

% Plot EP
L13 = line([EPz,EPz],[-2* EPd -EPd/2],'LineWidth',5, 'Color', 'b');
line([EPz,EPz],[EPd/2 2* EPd],'LineWidth',5, 'Color', 'b');
% Plot XP
L23 = line([XPz,XPz],[-2* XPd -XPd/2],'LineWidth',5, 'Color', 'r');
line([XPz,XPz],[XPd/2 2* XPd],'LineWidth',5, 'Color', 'r');
% Plot refractive plane H1,H2
L33 = line([H1,H1],[XPd -XPd],'LineStyle','--','LineWidth',1, 'Color', 'k');
% Plot focal plane
L43 = line([FPlz,FPlz],[XPd -XPd],'LineStyle','-.','LineWidth',2, 'Color', 'k');



xlim manual
xlim([0, 1.5]);

%% Initialise matrices for plotting

OutputRay = [];
rayNo = 1;

zRayPC = [0,0,0,XPz, Du + Dm, EPz,EPz, EPz+D] ;

for i = 1:iMax
    for j = 1
        for k = 1:20:kMax
            for l = 1
                % Translate from 4D Image to Sensor coordinates (z=0)              
                OutputRay(:,rayNo,1) = H_sensor_orientation * [i,j,k,l,1]'; 
                % Determine metric coordinates relative to principle axis
                % (z=0)
                OutputRay(:,rayNo,2) = H_project * H_abs_to_phi * OutputRay(:,rayNo,1);
                % Convert 2PP to ray positions and angles  (z = 0)
                OutputRay(:,rayNo,3) = H_phi_to_rel * OutputRay(:,rayNo,2);
                % Free space propagation to Image space exit pupil.(z=
                % 0)
                OutputRay(:,rayNo,4) = H_rel_to_XP * OutputRay(:,rayNo,3);
                % Calculate refraction through pupil centric camera model.
                % (z= EPz)
                OutputRay(:,rayNo,5) = H_XP_to_H1 * OutputRay(:,rayNo,4);
                % (z= du + dm)
                OutputRay(:,rayNo,6) = H_H2_to_EP * OutputRay(:,rayNo,5);
                 % (z= XPz)
                OutputRay(:,rayNo,7) = feval( CalOptions.Fn_DistortRay, OutputRay(:,rayNo,6), OutputRay(:,rayNo,2), CameraModel, CalOptions );
                %(z= XPz)
                % Determine ray positions and angles at UV parameterisation
                % plane. D = 1 (z= XPz + D)
                OutputRay(:,rayNo,8) = H_STtoUV * OutputRay(:,rayNo,7);
                if vignette
                    % Vignette rays at aperture
                    if OutputRay(1,rayNo,4)  > XPd/2
                        OutputRay(:,rayNo,5:8) = nan;
                    elseif OutputRay(1,rayNo,4)  < -XPd/2
                        OutputRay(:,rayNo,5:8) = nan;
                    end
                end
                
                
                % Plot image space per ray
                set(0, 'CurrentFigure', f1)
                yPlot = squeeze(OutputRay(1,rayNo,3:4));
                zPlot = squeeze(zRayPC(3:4));
                plot(zPlot,yPlot)
                % Plot object space per ray
                set(0, 'CurrentFigure', f2)
                yPlot = squeeze(OutputRay(1,rayNo,5:end));
                zPlot = squeeze(zRayPC(5:end));
                plot(zPlot,yPlot)
                % Plot camera per ray
                set(0, 'CurrentFigure', f3)
                yPlot = squeeze(OutputRay(1,rayNo,3:end));
                zPlot = squeeze(zRayPC(3:end));
                plot(zPlot,yPlot)
 
                rayNo = rayNo +1;
            end
        end
    end
end

set(0, 'CurrentFigure', f1)
legend([L11 L31],{'XP','H'})

set(0, 'CurrentFigure', f2)
legend([L12 L22 L32 L42],{'EP','XP','H','Fz'})

set(0, 'CurrentFigure', f3)
legend([L13 L23 L33 L43],{'EP','XP','H','Fz'})

end





