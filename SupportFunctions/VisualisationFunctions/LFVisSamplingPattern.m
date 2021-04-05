% Shows how to display epipolar plane images of sampling patterns
% in: 
%      H: intrinsic matrix
%      DistortionFunction:  handle to a function that maps a 4D ray to a distorted 4D ray,
%                           see DispTestDistortionModel for example
%
% Example usage:
%   DispSamplingPattern( EstCamIntrinsicsH, @DispTestDistortionModel )

function LFVisSamplingPattern(CameraModel,CalOptions)


    % Generally we want to set D_Disp to the focus depth of the camera

    PP = CameraModel.PhysicalParams;

    % Estimated focal plane in object space (position of UV plane)
    D_Disp = abs((PP.Fm*PP.Dm)/(PP.Dm-PP.Fm));
     D_Disp = 1;

    iMax = PP.LFSize(2);
    jMax = PP.LFSize(1);
    kMax = PP.LFSize(4);
    lMax = PP.LFSize(3);

    %---fix j,l at center---
    j = round((jMax-1)/2+1);
    l = round((lMax-1)/2+1);

    % propagate ray position, direction to s,t,u,v
    H_EPtoUV = [ ...
        1,0,    0,0,     0;  ...
        0,1,    0,0, 0;  ...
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
            SampleRay = [i,j,k,l,1]';
            Ray = PC_ObsToRay( SampleRay, CameraModel, CalOptions );
            Ray = H_EPtoUV * Ray;
            plot(Ray(3), Ray(1), 'r.');
        end
    end
    % draw left, right lines (max u, min u), and tracers along u
    for( i=linspace(1,iMax,100) )
        for( k=linspace(1,kMax, 11) )
            SampleRay = [i,j,k,l,1]';
            Ray = PC_ObsToRay( SampleRay, CameraModel, CalOptions );
            Ray = H_EPtoUV * Ray;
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
            SampleRay = [i,j,k,l,1]';
            Ray = PC_ObsToRay( SampleRay, CameraModel, CalOptions );
            Ray = H_EPtoUV * Ray;
            plot(Ray(3), Ray(1), 'r.');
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
            SampleRay = [i,j,k,l,1]';
            Ray = PC_ObsToRay( SampleRay, CameraModel, CalOptions );
            Ray = H_EPtoUV * Ray;
            plot(Ray(3), Ray(1), 'r.');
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
                    SampleRay = [i+iSub,j,k+kSub,l,1]';
                    Ray = PC_ObsToRay( SampleRay, CameraModel, CalOptions );
                    Ray = H_EPtoUV * Ray;
                    plot(Ray(3), Ray(1), '.', 'Color','k');
                end
            end

            % put a point at center of pixel also
            SampleRay = [i,j,k,l,1]';
            Ray = PC_ObsToRay( SampleRay, CameraModel, CalOptions );
            Ray = H_EPtoUV * Ray;
            plot(Ray(3), Ray(1), '.', 'Color', Col);
        end
        title('multiple samples per pixel, center of u range');
    end
end



