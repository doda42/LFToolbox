% LFWeightedDemosaic - demosaic a raw lenslet image guided by the white image
%
% Usage:
%     Raw = LFWeightedDemosaic( Raw1C, Weights, Belonging, DecodeOptions )
%
% Gradient-corrected bilinear demosaicing in which each neighbouring pixel is weighted by the white
% image, and only pixels under the same lenslet contribute. Used by the decode when
% DecodeOptions.WeightedDemosaic is true.
%
% Inputs:
%
%     Raw1C : raw single-channel lenslet image
%     Weights : per-pixel weights derived from the white image, same size as Raw1C
%     Belonging : per-pixel index of the lenslet each pixel belongs to, from LFMicrolensBelonging
%     DecodeOptions : struct of decode options; uses .Precision and .DemosaicOrder ('bggr', 'rggb',
%                     'gbrg' or 'grbg')
%
% Outputs:
%
%     Raw : demosaiced M x N x 3 lenslet image
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: LFMicrolensBelonging, LFWeightedInterp, LFDecodeLensletImageDirect, LFUtilDecodeLytroFolder

% Copyright (c) 2020 Mikael Le Pendu
%
% 2026: process pixels in blocks to limit memory use; error on an unknown Bayer pattern; help header

function [ Raw ] = LFWeightedDemosaic( Raw1C, Weights, Belonging, DecodeOptions )
%LFWEIGHTEDDEMOSAIC Perform a white lenslet image guided demosaicing on
%a raw lenslet image
%   Raw = LFWeightedDemosaic(Raw1C, Weights, Belonging, DecodeOptions)
%   Raw: demosaiced lenslet image
%   Raw1C: raw lenslet image
%   Weights: weights derived from the white lenslet image serving as guide for the demosaicing
%   Belonging: labelling of each pixel of the lenslet image defining their
%   belonging to a lenslet
%   DecodeOptions: use of the "Precision" and "DemosaicOrder" fields
fprintf('\nDemosaicing the lenslet image: \n');

BlockSize = 2^20;  % pixels processed at a time; each pixel's result is independent of the others

[M, N] = size(Raw1C);

Raw = zeros(M,N,3, DecodeOptions.Precision);

padsize = 2;
Raw = padarray(Raw, [padsize,padsize,0],0);
Raw1C = padarray(Raw1C, [padsize,padsize],0);
Weights = padarray(Weights, [padsize,padsize],0);
Belonging = padarray(Belonging, [padsize,padsize],0);
[M, N] = size(Raw1C);

a = 0.5;
b = 0.625;
c = 0.75;

BayerPattern = DecodeOptions.DemosaicOrder;
if strcmp(BayerPattern, 'bggr')
    Rstart = padsize + [2,2];
    G1start = padsize + [2,1];
    G2start = padsize + [1,2];
    Bstart = padsize + [1,1];

elseif strcmp(BayerPattern, 'rggb')
    Rstart = padsize + [1,1];
    G1start = padsize + [1,2];
    G2start = padsize + [2,1];
    Bstart = padsize + [2,2];

elseif strcmp(BayerPattern, 'gbrg')
    Rstart = padsize + [1,2];
    G1start = padsize + [1,1];
    G2start = padsize + [2,2];
    Bstart = padsize + [2,1];

elseif strcmp(BayerPattern, 'grbg')
    Rstart = padsize + [2,1];
    G1start = padsize + [2,2];
    G2start = padsize + [1,1];
    Bstart = padsize + [1,2];
else
    error('LFWeightedDemosaic: unknown DemosaicOrder ''%s''', BayerPattern);
end

%---Red pixels: red is known, interpolate green and blue---
fprintf('\t Red pixels:');
[uu, vv] = SiteList( Rstart, M, N, padsize );
for( BlockStart = 1:BlockSize:numel(uu) )
    BlockIdx = BlockStart:min(BlockStart+BlockSize-1, numel(uu));
    id = sub2ind([M, N], vv(BlockIdx), uu(BlockIdx));
    [GVal, DiagVal] = InterpRedBlue( Raw1C, Weights, Belonging, M, N, vv(BlockIdx), uu(BlockIdx), id, a, c );
    Raw(id) = Raw1C(id);
    Raw(id + M*N) = GVal;
    Raw(id + M*N*2) = DiagVal;
end
clear uu vv id GVal DiagVal
fprintf(' done\n');

%---Green pixels: green is known, interpolate red and blue---
fprintf('\t Green pixels:');
[uu1, vv1] = SiteList( G1start, M, N, padsize );
[uu2, vv2] = SiteList( G2start, M, N, padsize );
uu = [uu1;uu2];
vv = [vv1;vv2];
gg = [2*ones(size(vv1)); zeros(size(vv2))];
clear uu1 vv1 uu2 vv2
for( BlockStart = 1:BlockSize:numel(uu) )
    BlockIdx = BlockStart:min(BlockStart+BlockSize-1, numel(uu));
    id = sub2ind([M,N], vv(BlockIdx), uu(BlockIdx));
    [ValV, ValH] = InterpGreen( Raw1C, Weights, Belonging, M, N, vv(BlockIdx), uu(BlockIdx), id, b );
    Raw(id + M*N) = Raw1C(id);
    Raw(id + M*N.*(2 - gg(BlockIdx))) = ValV;
    Raw(id + M*N.*gg(BlockIdx)) = ValH;
end
clear uu vv gg id ValV ValH
fprintf(' done\n');

%---Blue pixels: blue is known, interpolate green and red---
fprintf('\t Blue pixels:');
[uu, vv] = SiteList( Bstart, M, N, padsize );
for( BlockStart = 1:BlockSize:numel(uu) )
    BlockIdx = BlockStart:min(BlockStart+BlockSize-1, numel(uu));
    id = sub2ind([M,N], vv(BlockIdx), uu(BlockIdx));
    [GVal, DiagVal] = InterpRedBlue( Raw1C, Weights, Belonging, M, N, vv(BlockIdx), uu(BlockIdx), id, a, c );
    Raw(id + M*N*2) = Raw1C(id);
    Raw(id + M*N) = GVal;
    Raw(id) = DiagVal;
end
fprintf(' done');

Raw = Raw(3:end-2,3:end-2,:);
%Raw = min(1, max(0, Raw));
end

%-----------------------------------------------------------------------------------------------------------------------
% Pixel positions of one Bayer site, as column vectors
function [uu, vv] = SiteList( Start, M, N, padsize )
u = Start(1):2:(N - padsize);
v = Start(2):2:(M - padsize);
[uu, vv] = meshgrid(u,v);
uu = uu(:);
vv = vv(:);
end

%-----------------------------------------------------------------------------------------------------------------------
% At red (blue) pixels: green from the 4-neighbourhood, blue (red) from the diagonals, both corrected by the
% local red (blue) gradient
function [GVal, DiagVal] = InterpRedBlue( Raw1C, Weights, Belonging, M, N, vv, uu, id, a, c )
id_grad(:,1) = sub2ind([M, N], vv + 2, uu);
id_grad(:,2) = sub2ind([M, N], vv - 2, uu);
id_grad(:,3) = sub2ind([M, N], vv, uu + 2);
id_grad(:,4) = sub2ind([M, N], vv, uu - 2);
Svals = Raw1C(id_grad);
Sconf = Weights(id_grad);
Sbelong = Belonging(id_grad) == repmat(Belonging(id),1,4);
Ssum = sum(Sconf.*Sbelong,2);
Sweight = Sconf.*Sbelong./repmat(Ssum,1,4);
grad = Raw1C(id) - sum(Svals.*Sweight,2);
grad(~isfinite(grad)) = 0;

clear id_grad Svals Sconf Sbelong Sweight

id_valG(:,1) = sub2ind([M, N], vv-1, uu);
id_valG(:,2) = sub2ind([M, N], vv+1, uu);
id_valG(:,3) = sub2ind([M, N], vv, uu-1);
id_valG(:,4) = sub2ind([M, N], vv, uu+1);
Gvals = Raw1C(id_valG);
Gconf = Weights(id_valG);
Gbelong = Belonging(id_valG) == repmat(Belonging(id),1,4);
Gsum = sum(Gconf.*Gbelong,2);
Gweight = Gconf.*Gbelong./repmat(Gsum,1,4);
Gweight(~isfinite(Gweight)) = 0.25;
% GVal = sum(Gvals.*Gweight,2) + a.*min(4/5*(Ssum + Weights(id))./Gsum,1).^2.*grad;
GVal = sum(Gvals.*Gweight,2) + a.*grad;

clear id_valG Gvals Gconf Gbelong Gweight Gsum

id_valD(:,1) = sub2ind([M, N], vv-1, uu-1);
id_valD(:,2) = sub2ind([M, N], vv-1, uu+1);
id_valD(:,3) = sub2ind([M, N], vv+1, uu+1);
id_valD(:,4) = sub2ind([M, N], vv+1, uu-1);
Dvals = Raw1C(id_valD);
Dconf = Weights(id_valD);
Dbelong = Belonging(id_valD) == repmat(Belonging(id),1,4);
Dsum = sum(Dconf.*Dbelong,2);
Dweight = Dconf.*Dbelong./repmat(Dsum,1,4);
Dweight(~isfinite(Dweight)) = 0.25;
% DiagVal = sum(Dvals.*Dweight,2) + c.*min(4/5*(Ssum + Weights(id))./Dsum,1).^2.*grad;
DiagVal = sum(Dvals.*Dweight,2) + c.*grad;
end

%-----------------------------------------------------------------------------------------------------------------------
% At green pixels: the vertical and horizontal neighbours, corrected by the local green gradient in each direction
function [ValV, ValH] = InterpGreen( Raw1C, Weights, Belonging, M, N, vv, uu, id, b )
id_grad(:,1) = sub2ind([M,N], vv + 2, uu);
id_grad(:,2) = sub2ind([M,N], vv - 2, uu);
id_grad(:,3) = sub2ind([M,N], vv, uu + 2);
id_grad(:,4) = sub2ind([M,N], vv, uu - 2);
id_grad(:,5) = sub2ind([M,N], vv - 1, uu - 1);
id_grad(:,6) = sub2ind([M,N], vv - 1, uu + 1);
id_grad(:,7) = sub2ind([M,N], vv + 1, uu + 1);
id_grad(:,8) = sub2ind([M,N], vv + 1, uu - 1);
id_grad(:,9) = id;
Gvals = Raw1C(id_grad);
Gconf = Weights(id_grad);
Gbelong = Belonging(id_grad) == repmat(Belonging(id),1,9);
Gweight = Gconf.*Gbelong;

H_v = diag([0.1, 0.1, -0.2, -0.2, -0.2, -0.2, -0.2, -0.2, 1]);
Gweight_v = Gweight*H_v;
sum_pos = sum(Gweight_v(:,1:2),2) + Gweight_v(:,9);
Gweight_v(:,1:2) = Gweight_v(:,1:2) ./ repmat(sum_pos,1,2);
Gweight_v(:,9) = Gweight_v(:,9) ./ sum_pos;

sum_neg = sum(Gweight_v(:,3:8),2);
Gweight_v(:,3:8) = -Gweight_v(:,3:8) ./ repmat(sum_neg,1,6);

gradG_v = sum(Gweight_v.*Gvals,2);
gradG_v(~isfinite(gradG_v)) = 0;

H_h = diag([-0.2, -0.2, 0.1, 0.1, -0.2, -0.2, -0.2, -0.2, 1]);
Gweight_h = Gweight*H_h;
sum_pos = sum(Gweight_h(:,3:4),2) + Gweight_h(:,9);
Gweight_h(:,3:4) = Gweight_h(:,3:4) ./ repmat(sum_pos,1,2);
Gweight_h(:,9) = Gweight_h(:,9) ./ sum_pos;

sum_neg = sum(Gweight_h(:,1:2),2) + sum(Gweight_h(:,5:8),2);
Gweight_h(:,1:2) = -Gweight_h(:,1:2) ./ repmat(sum_neg,1,2);
Gweight_h(:,5:8) = -Gweight_h(:,5:8) ./ repmat(sum_neg,1,4);

gradG_h = sum(Gweight_h.*Gvals,2);
gradG_h(~isfinite(gradG_h)) = 0;

clear id_grad Gvals Gconf Gbelong Gweight Gweight_h Gweight_v H_h H_v sum_pos sum_neg

id_valv(:,1) = sub2ind([M,N], vv-1, uu);
id_valv(:,2) = sub2ind([M,N], vv+1, uu);
vals_v = Raw1C(id_valv);
conf_v = Weights(id_valv);
belong_v = Belonging(id_valv) == repmat(Belonging(id),1,2);
sum_v = sum(conf_v.*belong_v,2);
weight_v = conf_v.*belong_v./repmat(sum_v,1,2);
weight_v(~isfinite(weight_v)) = 0.5;
% ValV = sum(vals_v.*weight_v,2) + b*min(2/9.*Gsum./sum_v,1).^2.*gradG_v;
ValV = sum(vals_v.*weight_v,2) + b.*gradG_v;

clear id_valv vals_v conf_v belong_v weight_v

id_valh(:,1) = sub2ind([M,N], vv, uu-1);
id_valh(:,2) = sub2ind([M,N], vv, uu+1);
vals_h = Raw1C(id_valh);
conf_h = Weights(id_valh);
belong_h = Belonging(id_valh) == repmat(Belonging(id),1,2);
sum_h = sum(conf_h.*belong_h,2);
weight_h = conf_h.*belong_h./repmat(sum_h,1,2);
weight_h(~isfinite(weight_h)) = 0.5;
% ValH = sum(vals_h.*weight_h,2) + b*min((2/9.*Gsum./sum_h),1).^2.*gradG_h;
ValH = sum(vals_h.*weight_h,2) + b.*gradG_h;
end
