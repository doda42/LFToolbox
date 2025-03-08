
function   LFCalcReProjError(CameraModel,Options)

Options.NInverse_Distortion_Iters = 1;
% Create Ray set to test, extend to test across entire LF
error =[];
for U = [1,136]
    for V = [1,136]
        figure;
        for Iter = 1:12
            Options.NInverse_Distortion_Iters = Iter;

            Idx_U = [8,8,V,U,1]';
            % Project ray into object space
            Ray_D = PC_ObsToRay( Idx_U, CameraModel, Options );
            % Sample and undistort projected ray
            Idx_DU = PC_RayToObs( Ray_D, CameraModel, Options );
            % Collect aggregate data across ; field, aperture
            % Report Radial error
            diff = (Idx_DU - Idx_U)';
            error(Iter) = sqrt(diff(3)^2 + diff(4)^2);
            fprintf('\n Iter: %d Error: %0.6f \n',Iter,error(Iter));
            fprintf('')

        end
        plot(error,'r');
        title(sprintf('Undistortion error across field: U = %s, V = %s',num2str(U),num2str(V)));
        xlabel('Undistort iterations');
        ylabel('Error - px')

    end
end

