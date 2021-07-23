function LF = MOD_LFCutoutLensletSimple( LF, maskRadius)

% maskRadius = LFDefaultVal('maskRadius', 7);

S0 = (size(LF,2)+1)/2;
T0 = (size(LF,1)+1)/2;
[Sidx, Tidx] = meshgrid(1:size(LF,2), 1:size(LF,1));
mask = (Tidx - T0).^2 + (Sidx - S0).^2 <= maskRadius.^2;



%---Reinsert---
for Kidx = 1:size(LF,4)
    for Lidx = 1:size(LF,3)

        CurSlice = LF(:,:,Lidx,Kidx, 1:3);
        LF(:,:,Lidx,Kidx, 1:3) = CurSlice .* mask;
    end
end

fprintf('\n');
end