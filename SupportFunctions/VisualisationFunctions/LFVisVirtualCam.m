function LFVisVirtualCam(CameraModel,CalOptions)
% Function shows sampling pattern of LF camera in SU space with D = 1m
% Visualize what the sub-views see, for a horizontal slice, i.e. fix nt, nv
PP = CameraModel.PhysicalParams;
LFFigure;
clf
hold on
grid on
axis equal
nt=round(PP.Csx); % May not be correct
nv=round(PP.Cuy);
% for ns=[1,round(size(LF,2)/2),size(LF,2)]  % center view and extents
for ns=1:PP.LFSize(2)  % center view and extents

	for nu=(0:round((PP.LFSize(4)-1)/16):PP.LFSize(4)-1)+1 % split into 8
        
		Idx = [ns,nt,nu,nv,1]';
        %todo: add modular functionality
        Ray = PC_ObsToRay( Idx, CameraModel,CalOptions );
        
		plot([Ray(1), Ray(3)+Ray(1)], [0,1], '-')
	end
end

ax = axis;
ax(4) = 1.1;
axis(ax);
plot(ax(1:2), [0,0],'r');
plot(ax(1:2), [1,1],'r');
text(0.9*ax(1), 0.05, 's,t', 'color','r');
text(0.9*ax(1), 1.05, 'u,v', 'color','r');
xlabel('x');
ylabel('z');

end

