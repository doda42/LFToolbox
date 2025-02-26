
function Poses = LFVisualisePoses(RobotScript)
% InFile = '/Volumes/dougBrain1/Plenoptoscope/LFDistortion/Posechecking/URScript/2019sept9cal.script';
% OutFile = '/Volumes/dougBrain1/Plenoptoscope/LFDistortion/Posechecking/URScript/2019sept9autofix.script';

%---read file---
Poses = URReadScriptG( RobotScript );
NPoses = size(Poses,1);

%---draw poses---
figure(1);
cla
DrawVecSize = 0.1;
for( iPose = 1:NPoses )
	iPose
	CurPose = Poses(iPose,:);
	Rot = CurPose(:,4:6);
	RotAxis = Rot ./ norm(Rot);
	RotAngle = norm(Rot);
	
	RotMat = axang2rotm( [RotAxis,RotAngle] );
	ddplot3([CurPose(1:3); CurPose(1:3) + DrawVecSize.*RotMat(:,1)']', 'r.-');
	hold on
	grid on
	axis equal
	ddplot3([CurPose(1:3); CurPose(1:3) + DrawVecSize.*RotMat(:,2)']', 'g.-');
	YEnd = CurPose(1:3) + DrawVecSize.*RotMat(:,3)';
	ddplot3([CurPose(1:3); YEnd]', 'b.-');
	
	ZEnd = CurPose(1:3) + 1.2*DrawVecSize.*RotMat(:,2)';
	h=text(ZEnd(1),ZEnd(2), ZEnd(3), sprintf('%d', iPose),'FontSize',15);
end




