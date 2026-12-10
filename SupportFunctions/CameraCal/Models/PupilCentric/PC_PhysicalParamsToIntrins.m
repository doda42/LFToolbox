% PC_PhysicalParamsToIntrins - build the pupil-centric intrinsic matrices from physical camera parameters
%
% Usage:
%     [EstCamIntrinsicsH, EstInterH, EstInterInvH] = PC_PhysicalParamsToIntrins( PhysicalParams )
%
%
% Chains sensor, microlens projection, exit pupil, main lens refraction and entrance pupil steps.
% The main lens principal axis defines the coordinate system, so decentring terms are relative to it.
%
% Outputs:
%     EstCamIntrinsicsH : [i,j,k,l,1] samples to [s,t,u,v,1] rays at the entrance pupil
%     EstInterH : [i,j,k,l,1] samples to positions and directions at the microlens array
%     EstInterInvH : entrance pupil rays back to the microlens array, used by the 4D distortion model
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: PC_OptParamsToModel, D4D_CalcRayPosition

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% Pupil-centric camera model, 2021-2025, Doug Palmer
% 2026: X-direction refraction term used the Y-direction pupil value

function [EstCamIntrinsicsH, EstInterH,EstInterInvH] = PC_PhysicalParamsToIntrins( PhysicalParams )

%---Extract variables from struct for convenience
[Fsx, Fsy, Fux, Fuy, Csx, Csy, Cux, Cuy, Du, Dm, Fm, ~, XPgradH, XPgradV, LFSize, ~] = ...
    LFStruct2Var( PhysicalParams, 'Fsx','Fsy','Fux','Fuy','Csx','Csy','Cux','Cuy','Du','Dm','Fm','XPz','XPgradH','XPgradV', 'LFSize','ResampRate' );
% ResampRate is not applied: the decode's sampling is already built into Fuy, see PC_CalInit

% Exit pupil gradient in px/mm (dJ/dL)
Mx = Fux/(XPgradH * Fsx);
My = Fuy/(XPgradV * Fsy);

% Exit pupil distance from the gradient, so it follows changes in Du
XPzX = Du/Mx;
XPzY = Du/My;

% Position of the exit pupil relative to the main lens, and of the entrance pupil
AxX = XPzX - Dm;
Fvec = Fm * sign(AxX); % the exit pupil is always seen through the lens; the sign handles either side
AnX = (AxX * Fvec)/(AxX + Fvec + eps);
AxY = XPzY - Dm;
Fvec = Fm * sign(AxY);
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
    -1/Fm,     0,        AxX/(AnX + eps),   0,                      0;  ...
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
% Inverse of the main lens propagation
EstInterInvH = inv(H_H_to_EP * H_XP_to_H * H_rel_to_XP);
end


