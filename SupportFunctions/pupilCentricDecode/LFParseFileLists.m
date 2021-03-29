function outList = LFParseFileLists(inList,parsStr)
% This function removes files with filenames (including path) that contain
% the string '._' associated with automatically generated DS_Store files on
% OSx systems.
% INPUT: nameList - list of file names as 1D cell array
%        str - string to be parsed '._' is default.
% OUTPUT: Parsed list of file names.

%parsStr = LFDefaultVal(parsStr,'._');

tempList = inList;
goodNameIdx = false(size(tempList));
sortIdx = 1;
for fileIdx = 1:length(tempList) 
    CurFname = tempList{fileIdx};
    if ~contains(CurFname, parsStr)
        goodNameIdx(sortIdx) = 1;        
    else 
        fprintf('\n DS_Store File removed: ');
        disp(CurFname);
    end
    sortIdx = sortIdx + 1;
end

outList = inList(goodNameIdx);
