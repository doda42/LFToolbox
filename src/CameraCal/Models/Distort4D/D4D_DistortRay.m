 function Ray = D4D_DistortRay( Ray, Ray_MLA, CameraModel, CalOptions)
    if( ~isempty(CameraModel.Distortion)  )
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
        
        CurrRay = PCcalcRayPosition(CameraModel,Ray,K0,L0,S0,T0,radiusMLA,radiusEP);
        [rayDirection,rayPositionEP,~, ~, ~, ~, ~, ~, ~] = CurrRay{:};
        [dTheta,dGamma] = PCapplyDistortionModels(CalOptions.DistortionModel.ModelsToOpt, CameraModel.Distortion,CurrRay);
        
        % Remove centring terms
        rayPosition = bsxfun(@plus, rayPositionEP, [S0;T0]); 
        rayDirection(1,:) = rayDirection(1,:) + dTheta;
        rayDirection(2,:) = rayDirection(2,:) + dGamma;
        
        % Outputs
        Ray(1:2,:) = rayPosition .* radiusEP;
        Ray(3:4,:) = rayDirection ;
    end
end