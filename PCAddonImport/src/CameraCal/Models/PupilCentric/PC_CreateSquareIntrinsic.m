function H = PC_CreateSquareIntrinsic(H)

    ST_ST_Slope = mean([H(1,1), H(2,2)]);
    ST_UV_Slope = mean([H(1,3), H(2,4)]);
    UV_ST_Slope = mean([H(3,1), H(4,2)]);
    UV_UV_Slope = mean([H(3,3), H(4,4)]);
    
    H(1,1) = ST_ST_Slope;
    H(2,2) = ST_ST_Slope;
    H(1,3) = ST_UV_Slope;
    H(2,4) = ST_UV_Slope;
    
    H(3,1) = UV_ST_Slope;
    H(4,2) = UV_ST_Slope;
    H(3,3) = UV_UV_Slope;
    H(4,4) = UV_UV_Slope;
end