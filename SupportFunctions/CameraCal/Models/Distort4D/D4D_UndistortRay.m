function Ray = D4D_UndistortRay( Ray, CameraModel,CalOptions)
    if( isempty(CameraModel.Distortion) )
        return;  % no distortion estimate yet, e.g. straight after initialisation
    end
    % Unpack parameters
    CalOptions = LFDefaultField( 'CalOptions', 'NInverse_Distortion_Iters', 3 );
    % Normalised Radial Offsets for Radial distortion 
    if any(strcmp(CalOptions.DistortionModel.ModelsToOpt,'cen'))
        K0 = CameraModel.Distortion(1); 
        L0 = CameraModel.Distortion(2);
        S0 = CameraModel.Distortion(3);
        T0 = CameraModel.Distortion(4);
    else
        K0 = 0;
        L0 = 0;
        S0 = 0;
        T0 = 0;
    end
    
    % Normalise coordinate systems at pupil and MLA        
    radiusMLA = CameraModel.NormTerm(1);
    radiusEP = CameraModel.NormTerm(2);
    
    % Calculate normalised coordinates at EP, MLA
    rayTemp = Ray;
   
    for( InverseIters = 1:CalOptions.NInverse_Distortion_Iters )
        % Calculate ray positions at EP and MLA from previous estimate of Ray 
        CurrRay = D4D_CalcRayPosition(CameraModel,rayTemp,K0,L0,S0,T0,radiusMLA,radiusEP);
        [dTheta,dGamma] = D4D_ApplyDistortion(CalOptions.DistortionModel.ModelsToOpt, CameraModel.Distortion,CurrRay);

        % Update undistorted ray estimate ( non compounding) 
        rayTemp(3,:) = Ray(3,:) - dTheta;
        rayTemp(4,:) = Ray(4,:) - dGamma;
        
    end
    Ray(3:4,:) = rayTemp(3:4,:);
    clear rayPositionEP rayPositionMLA CurrRay
end
