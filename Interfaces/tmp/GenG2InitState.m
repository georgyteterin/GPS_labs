clear, clc

OctalInitState = ...
    [0017, 0541, 1714, 1151, 1651, ...
    0103, 0543, 1506, 1065, 1564, ...
    1365, 1541, 1327, 1716, 1635, ...
    1002, 1015, 1666, 0177, 1353, ...
    0426, 0227, 0506, 0336, 1333, ...
    1745];

for CodeNum = 38:63
    NumDiff = CodeNum - 37;
    % MakeFull(oct2poly(OctalInitState(NumDiff)))
    num = oct2poly(OctalInitState(NumDiff));
    fprintf("%d", MakeFull(num)); fprintf("\n")
end

function FullBin = MakeFull(input)
    len = length(input);
    FullBin = input;
    if len < 10
        FullBin = [zeros(1, 10 - len) input];
    end
end

