% FlattenStruct - flatten the fields of a struct into one column vector
%
% Usage:
%     [Params, ParamInfo] = FlattenStruct( P )
%
% Used by the camera models' *_ModelToOptParams functions to pack the parameters for optimization
% into the single vector that lsqnonlin expects. UnflattenStruct reverses the process.
%
% Inputs:
%
%     P : struct of numeric fields of any size
%
% Outputs:
%
%     Params : column vector of all the fields' values, in field order
%     ParamInfo : struct with .FieldNames and .SizeInfo, the field names and their sizes
%
% User guide: <a href="matlab:which LFToolbox.pdf; open('LFToolbox.pdf')">LFToolbox.pdf</a>
% See also: UnflattenStruct, TL_ModelToOptParams, PC_ModelToOptParams, LFCalRefine

% Copyright (c) 2013-2020 Donald G. Dansereau
%
% 2026: help header

function [Params, ParamInfo] = FlattenStruct(P)
Params = [];
ParamInfo.FieldNames = fieldnames(P);
for( i=1:length( ParamInfo.FieldNames ) )
	CurFieldName = ParamInfo.FieldNames{i};
	CurField = P.(CurFieldName);
	ParamInfo.SizeInfo{i} = size(CurField);
	Params = [Params; CurField(:)];
end
end