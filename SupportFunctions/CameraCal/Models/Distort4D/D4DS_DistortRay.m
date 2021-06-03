 function Ray = D4DS_DistortRay( Ray, Ray_MLA, CameraModel, Options)
    % DEV NOTE: && any(CameraModel.Distortion(:)~=0) removed, will not
    % start.
    if( ~isempty(CameraModel.Distortion)  )

        % Radial distortion
        Nu1 = CameraModel.Distortion(1);
        Nu2 = CameraModel.Distortion(2);
        Nu3 = CameraModel.Distortion(3);
        

        if( length(CameraModel.Distortion) > 3 )
            % Spherical 
            Nst2 = CameraModel.Distortion(4);
            Nst3 = CameraModel.Distortion(5);
            % Normalised Radial Offsets
            K0 = CameraModel.Distortion(6); 
            L0 = CameraModel.Distortion(7);
            S0 = CameraModel.Distortion(8);
            T0 = CameraModel.Distortion(9);
        else
            Nst2 = 0;
            Nst3 = 0;
            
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

 
        % Remove offset from position at microlens (Difference between optical centre and centre of radial distortion
        fieldPosition = Ray_MLA(1:2,:) ./ kMax; % Normalise both axes to same scale
        fieldPosition = bsxfun(@minus, fieldPosition, [K0;L0]); %centering terms not presently used

%         % Normalise pupil and Offset aperture position 
        rayPosition = Ray(1:2,:) ./ sMax;
        rayPosition = bsxfun(@minus, rayPosition, [S0;T0]); 

        rayDirection = Ray(3:4,:);
        
        X2 = fieldPosition(1,:).^2; % position at microlens array
        Y2 = fieldPosition(2,:).^2;
        x2 = rayPosition(1,:).^2; % position at aperture (Exit pupil)
        y2 = rayPosition(2,:).^2;

        R = sqrt(X2 + Y2); % Radius at Microlens array (k,l)
        r = sqrt(x2 + y2); % Radius at aperture (s,t)

        % Add radial distortion model: du/du
        dTheta_radDist = (1 + (Nu1 .* R.^2) + (Nu2 .* R.^4) + (Nu3 .* R.^6));
        dGamma_radDist = (1 + (Nu1 .* R.^2) + (Nu2 .* R.^4) + (Nu3 .* R.^6));
        
        %  Add Spherical model: du/(ds + dt) - removed defocus term Nst1
        dTheta_sphere = rayPosition(1,:) .* ( Nst2 .* r.^2 + Nst3 .* r.^4);
        dGamma_sphere = rayPosition(2,:) .* ( Nst2 .* r.^2 + Nst3 .* r.^4);

        rayDirection(1,:) = rayDirection(1,:) .* (dTheta_radDist + dTheta_sphere); 
        rayDirection(2,:) = rayDirection(2,:) .* (dGamma_radDist + dGamma_sphere); 

        Ray(3:4,:) = rayDirection ;
    end
end