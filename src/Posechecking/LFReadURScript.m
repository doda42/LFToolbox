function Poses = URReadScriptG( InFile )

fid = fopen(InFile,'r','native','UTF-8');     % Open the file

Poses=[];
NPoses = 0;
while( 1 )
    CurLine = fgetl(fid);       % Read the first line from the file
	if( isequal(CurLine,-1) )
		break;
	end
	IsMove = regexp(CurLine, '\s*global\sWaypoint.*\_p\=');
	if( isempty(IsMove) )
		continue;
	end
	
	StartIdx = strfind( CurLine, '[' );
	StopIdx = strfind( CurLine, ']' );
	if( isempty(StartIdx) || isempty(StopIdx) )
		continue;
	end
	
	CurLine = CurLine(StartIdx+1:StopIdx-1);
	CurVals = sscanf(CurLine, '%g,');
	
	NPoses = NPoses+1;
	Poses(NPoses,:) = CurVals;
end    
	
fclose(fid);