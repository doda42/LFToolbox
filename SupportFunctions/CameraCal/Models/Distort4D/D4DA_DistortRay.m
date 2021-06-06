 function Ray = D4DA_DistortRay( Ray, Ray_MLA, CameraModel, Options)
    % DEV NOTE: && any(CameraModel.Distortion(:)~=0) removed, will not
    % start.
    if( ~isempty(CameraModel.Distortion)  )

%         % Radial distortion
        Nu1 = CameraModel.Distortion(1);
        Nu2 = CameraModel.Distortion(2);
        Nu3 = CameraModel.Distortion(3);

        % Spherical 
        Nst2 = CameraModel.Distortion(4);
        Nst3 = CameraModel.Distortion(5);
        
        % Field Curvature
        Nuv1 = CameraModel.Distortion(6);
        Nuv2 = CameraModel.Distortion(7);
        Nuv3 = CameraModel.Distortion(8);
             
%         % Tangential distortion
%         Nuv4 = CameraModel.Distortion(9);
%         Nuv5 = CameraModel.Distortion(10);
%         Nuv6 = CameraModel.Distortion(11);
%         Nuv7 = CameraModel.Distortion(12);
%         Nuv8 = CameraModel.Distortion(13);

        Nuv4 = 0;
        Nuv5 = 0;
        Nuv6 = 0;
        Nuv7 = 0;
        Nuv8 = 0;
           
        % Astigmatism
        Ntuv1 = CameraModel.Distortion(14);
        
%         % Coma
%         Nstuv1 = CameraModel.Distortion(15);
%         Nstuv2 = CameraModel.Distortion(16);
        Nstuv1 = 0;
        Nstuv2 = 0;

       
        % Normalised Radial Offsets 

        if( length(CameraModel.Distortion) > 16 )
            K0 = CameraModel.Distortion(17); 
            L0 = CameraModel.Distortion(18);
            S0 = CameraModel.Distortion(19);
            T0 = CameraModel.Distortion(10);
        else
            K0 = 0;
            L0 = 0;
            S0 = 0;
            T0 = 0;
        end
            
        % Normalise coordinate systems at pupil and MLA        
        sMax = CameraModel.NormTerm(1);
        tMax = CameraModel.NormTerm(2);
        kMax = CameraModel.NormTerm(3);
        lMax = CameraModel.NormTerm(4);
        
        rMax = sqrt(sMax^2 + tMax^2);
        RMax = sqrt(kMax^2 + lMax^2);

 
        % Normalise field and offset MLA position
        fieldPosition = Ray_MLA(1:2,:) ./ RMax; % Normalise both axes to same scale
        fieldPosition = bsxfun(@minus, fieldPosition, [K0;L0]); %centering terms not presently used

        % Normalise pupil and offset EP position 
        rayPosition = Ray(1:2,:) ./ rMax;
        rayPosition = bsxfun(@minus, rayPosition, [S0;T0]); 

        rayDirection = Ray(3:4,:);
        
        X2 = fieldPosition(1,:).^2; % position at microlens array
        Y2 = fieldPosition(2,:).^2;
        x2 = rayPosition(1,:).^2; % position at aperture (Exit pupil)
        y2 = rayPosition(2,:).^2;

        R = sqrt(X2 + Y2); % Radius at Microlens array (k,l)
        r = sqrt(x2 + y2); % Radius at aperture (s,t)

        % Add radial distortion model: du/du
        dTheta_radDist = 1 + (Nu1 .* R.^2) + (Nu2 .* R.^4) + (Nu3 .* R.^6);
        dGamma_radDist = 1 + (Nu1 .* R.^2) + (Nu2 .* R.^4) + (Nu3 .* R.^6);
        
        %  Add Spherical model: du/(ds + dt) - removed defocus term Nst1
        dTheta_sphere = rayPosition(1,:) .* ( Nst2 .* r.^2 + Nst3 .* r.^4);
        dGamma_sphere = rayPosition(2,:) .* ( Nst2 .* r.^2 + Nst3 .* r.^4);
        
        % Add Field curvature model: du/(ds * du + dv)
        dTheta_fCurve = rayPosition(1,:) .* ((Nuv1 .* R.^2) + (Nuv2 .* R.^4) + (Nuv3 .* R.^6));
        dGamma_fCurve = rayPosition(2,:) .* ((Nuv1 .* R.^2) + (Nuv2 .* R.^4) + (Nuv3 .* R.^6));

        % Add Tangential distortion model: du/du
        dTheta_tang = (Nuv4 .* (R.^2 + (2 .* fieldPosition(1,:).^2)) + (2 .* Nuv5 .* fieldPosition(1,:) .* fieldPosition(2,:))) .* (1 + Nuv6 .* R.^2 + Nuv7 .* R.^4 + Nuv8 .* R.^6);
        dGamma_tang = (Nuv5 .* (R.^2 + (2 .* fieldPosition(2,:).^2)) + (2 .* Nuv4 .* fieldPosition(1,:) .* fieldPosition(2,:))) .* (1 + Nuv6 .* R.^2 + Nuv7 .* R.^4 + Nuv8 .* R.^6);
       
        % Add Astigmatism model: du/(ds + du + dv) - remove Nsuv1
        dTheta_astig = 0; % 3rd order is relative to an axis
        dGamma_astig = Ntuv1 .* rayPosition(2,:) .* R.^2;

        % Add Coma model: du/(ds + dt + du + dv)
        dTheta_coma = ((Nstuv1 .* 2 .* rayPosition(1,:) .* rayPosition(2,:)) + (4 .* Nstuv2 .* (x2 + y2) .* rayPosition(1,:) .* rayPosition(2,:))) .* R;
        dGamma_coma = ((Nstuv1 .* (x2 + (3 .* y2))) + (Nstuv2 .* (x2.^2 + (5 .* x2 .* y2) + (6 .* y2.^2)))) .* R;

        % Calculate distorted ray direction from sum of terms
        rayDirection(1,:) = rayDirection(1,:) .* (dTheta_radDist + dTheta_sphere + dTheta_fCurve + dTheta_tang + dTheta_astig + dTheta_coma); 
        rayDirection(2,:) = rayDirection(2,:) .* (dGamma_radDist + dGamma_sphere + dGamma_fCurve + dGamma_tang + dGamma_astig + dGamma_coma); 

        Ray(3:4,:) = rayDirection ;
    end
end