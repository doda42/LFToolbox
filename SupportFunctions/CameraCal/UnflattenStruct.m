% UnflattenStruct - rebuild a struct from a vector flattened by FlattenStruct
%
% Usage:
%     P = UnflattenStruct( Params, ParamInfo )
%
% The inverse of FlattenStruct. Used by the camera models' *_OptParamsToModel functions to unpack
% the optimizer's parameter vector.
%
% Inputs:
%
%     Params : vector of values, in the order FlattenStruct produced them
%     ParamInfo : struct with .FieldNames and .SizeInfo, as returned by FlattenStruct
%
% Outputs:
%
%     P : struct with the original field names and sizes
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: FlattenStruct, TL_OptParamsToModel, PC_OptParamsToModel, LFCalRefine

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% 2026: help header

function [P] = UnflattenStruct(Params, ParamInfo)
CurIdx = 1;
for( i=1:length( ParamInfo.FieldNames ) )
	CurFieldName = ParamInfo.FieldNames{i};
	CurSize = ParamInfo.SizeInfo{i};
	CurField = Params(CurIdx + (0:prod(CurSize)-1));
	CurIdx = CurIdx + prod(CurSize);
	CurField = reshape(CurField, CurSize);
	P.(CurFieldName) = CurField;
end
end