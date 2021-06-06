% todo[doc]
% The main lens principal axis defines the coordinate system, so that decentering terms are relative
% to that.
function [EstCamIntrinsicsH, EstInterH,EstInterInvH] = PC_PhysicalParamsToIntrins( PhysicalParams )

% PhysicalParams

%---
% Extract variables from struct for convenience
[Fsx, Fsy, Fux, Fuy, Csx, Csy, Cux, Cuy, Du, Dm, Fm, ~, XPgradH, XPgradV, LFSize, ResampRate] = ...
	LFStruct2Var( PhysicalParams, 'Fsx','Fsy','Fux','Fuy','Csx','Csy','Cux','Cuy','Du','Dm','Fm','XPz','XPgradH','XPgradV', 'LFSize','ResampRate' );
%---
% TODO: Incorporate the resampling rate. At present, Fuy is already
% modified through sample rate.

% resampling during the decode has changed the effective sample rates, correct here
% Fsx = Fsx * ResampRate(1);
% Fsy = Fsy * ResampRate(2);
% Fux = Fux * ResampRate(3);
% Fuy = Fuy * ResampRate(4);



% Exit pupil gradient in px/mm (dJ/dL)
Mx = Fux/(XPgradH * Fsx);
My = Fuy/(XPgradV * Fsy);

% Calulate XPz from gradient to allow for change in Du
XPzX = Du/Mx; % Remove if unstable
XPzY = Du/My; % Remove if unstable

% Absolute position of entrance and exit pupils wrt sensor z = 0
% The values of XPgrad are encoded into the decode, this does not need to
% be optimised. 

AxX = XPzX - Dm; 
Fvec = Fm * sign(AxX); % XP is always seen through lens system, this handles CS changes byu making F a vector
AnX = (AxX * Fvec)/(AxX + Fvec + eps);
AxY = XPzY - Dm; 
Fvec = Fm * sign(AxY); % XP is always seen through lens system, this handles CS changes byu making F a vector
AnY = (AxY * Fvec)/(AxY + Fvec + eps); 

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
    1,0,    XPzX + Du,0,          0;  ...
    0,1,    0,XPzY + Du,          0;  ...
    0,0,    1,0,            0;  ...
    0,0,    0,1,            0;  ...
    0,0,    0,0,            1];

% Refraction through Pupil centric lens system and propagation to H1 /H2 
H_XP_to_H = [ ...
    1,          0,        -AxX,      0,           0;  ...
    0,          1,        0,         -AxY,      0;  ...
    -1/Fm,     0,        AxX/(AnY + eps),   0,                      0;  ...
    0,          -1/Fm,   0,         AxY/(AnY + eps),   0;  ...
    0,          0,        0,        0,            1];
% Propagate to Entrance Pupil (s,t plane)
H_H_to_EP = [ ...
        1,0,    AnX,0,          0;  ...
        0,1,    0,AnY,          0;  ...
        0,0,    1,0,            0;  ...
        0,0,    0,1,            0;  ...
        0,0,    0,0,            1];
% Concatenate matrices for calibration routine
% Partial transfer; Sensor to MLA as angle, position
EstInterH = H_phi_to_rel * H_project * H_abs_to_phi * H_sensor_orientation;
EstCamIntrinsicsH =  H_H_to_EP * H_XP_to_H * H_rel_to_XP * EstInterH; 
% Inverse main lens propagation for rectification
% EstInterInvH = H_rel_to_XP * H_XP_to_H * H_H_to_EP;
EstInterInvH = inv(H_H_to_EP * H_XP_to_H * H_rel_to_XP);
end


