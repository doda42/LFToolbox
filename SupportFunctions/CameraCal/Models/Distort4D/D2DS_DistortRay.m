 function Ray = D2DS_DistortRay( Ray, Ray_MLA, CameraModel, Options)
    % DEV NOTE: && any(CameraModel.Distortion(:)~=0) removed, will not
    % start.
    if( ~isempty(CameraModel.Distortion)  )

        % Radial distortion
        Nu1 = CameraModel.Distortion(1);
        Nu2 = CameraModel.Distortion(2);
        Nu3 = CameraModel.Distortion(3);

        % Normalised Radial Offsets 

        if( length(CameraModel.Distortion) > 3 )
            K0 = CameraModel.Distortion(4); 
            L0 = CameraModel.Distortion(5);
            S0 = CameraModel.Distortion(6);
            T0 = CameraModel.Distortion(7);
        else
            K0 = 0;
            L0 = 0;
            S0 = 0;
            T0 = 0;
        end
        
        if( length(CameraModel.Distortion) > 8 )   
        % Tangential distortion
            Nuv4 = CameraModel.Distortion(8);
            Nuv5 = CameraModel.Distortion(9);
            Nuv6 = CameraModel.Distortion(10);
            Nuv7 = CameraModel.Distortion(11);
            Nuv8 = CameraModel.Distortion(12);
        else
            Nuv4 = 0;
            Nuv5 = 0;
            Nuv6 = 0;
            Nuv7 = 0;
            Nuv8 = 0;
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

        % Add Tangential distortion model: du/du
        dTheta_tang = (Nuv4 .* (R.^2 + (2 .* fieldPosition(1,:).^2)) + (2 .* Nuv5 .* fieldPosition(1,:) .* fieldPosition(2,:))) .* (1 + Nuv6 .* R.^2 + Nuv7 .* R.^4 + Nuv8 .* R.^6);
        dGamma_tang = (Nuv5 .* (R.^2 + (2 .* fieldPosition(2,:).^2)) + (2 .* Nuv4 .* fieldPosition(1,:) .* fieldPosition(2,:))) .* (1 + Nuv6 .* R.^2 + Nuv7 .* R.^4 + Nuv8 .* R.^6);

        % Calculate distorted ray direction from sum of terms
        rayDirection(1,:) = rayDirection(1,:) .* (dTheta_radDist + dTheta_tang ); 
        rayDirection(2,:) = rayDirection(2,:) .* (dGamma_radDist + dGamma_tang ); 

        Ray(3:4,:) = rayDirection ;
    end
end