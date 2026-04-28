function CACode = GenCACode(SigNum, NumCycles)
%
% Функция генерирует заданное число периодов (циклов) C/A кода системы GPS,
% т.е. массив-строку длиной кратной 1023.
%  
% SigNum    - номер кода, 1...63;
% NumCycles - количество периодов C/A кода по 1023 отсчёта (1...1000), по
%   умолчанию NumCycles = 1.
%
% CACode    - массив строка 1хNumCycles*1023, содержащая NumCycles периодов
%   C/A кода.
% =========================================================================

arguments
    SigNum 
    NumCycles = 1;
end

if SigNum > 63
    error("SigNum must not be greater than 63");
end

% Константы

    NumTaps = 1023;
    InitVec = [1 1 1 1 1 1 1 1 1 1];
    G1.Poly = logical([0 0 1 0 0 0 0 0 0 1]);
    G2.Poly = logical([0 1 1 0 0 1 0 1 1 1]);

% Алгоритм
    
    G1.Register = InitVec;
    if (SigNum >= 1) && (SigNum <= 37) 
        G2.Register = InitVec;
    else 
        G2.Register = GenG2InitState(SigNum);
    end
    [G1.i, G2.i] = deal(0);

    CACode = zeros(1, NumTaps);
    for j_tap = 1 : NumTaps
    
        [G1.Register, G1.i] = Shift(G1.Register, G1.Poly);
        if (SigNum >= 1) && (SigNum <= 37) 
            G2.i                = GenG2i(G2.Register, SigNum);
            G2.Register         = Shift(G2.Register, G2.Poly);
        else 
            [G2.Register, G2.i] = Shift(G2.Register, G2.Poly);
        end

        CACode(j_tap) = mod(sum([G1.i, G2.i]), 2);
    end

    CACode = repmat(CACode, 1, NumCycles);
end

% Сдвиговый регистр
function [ShiftedVec, OutputBit] = Shift(InputVec, Poly)
    ShiftedVec = InputVec;
    XorBit     = mod(sum(InputVec(Poly)), 2);
    ShiftedVec = [XorBit ShiftedVec(1 : end - 1)];
    OutputBit  = InputVec(end);
end

% Генерация G2_i
function G2i = GenG2i(InputVec, CodeNum)

    outputs{1}  = [2, 6];
    outputs{2}  = [3, 7];
    outputs{3}  = [4, 8];
    outputs{4}  = [5, 9];
    outputs{5}  = [1, 9];
    outputs{6}  = [2, 10];
    outputs{7}  = [1, 8];
    outputs{8}  = [2, 9];
    outputs{9}  = [3, 10];
    outputs{10} = [2, 3];
    outputs{11} = [3, 4];
    outputs{12} = [5, 6];
    outputs{13} = [6, 7];
    outputs{14} = [7, 8];
    outputs{15} = [8, 9];
    outputs{16} = [9, 10];
    outputs{17} = [1, 4];
    outputs{18} = [2, 5];
    outputs{19} = [3, 6];
    outputs{20} = [4, 7];
    outputs{21} = [5, 8];
    outputs{22} = [6, 9];
    outputs{23} = [1, 3];
    outputs{24} = [4, 6];
    outputs{25} = [5, 7];
    outputs{26} = [6, 8];
    outputs{27} = [7, 9];
    outputs{28} = [8, 10];
    outputs{29} = [1, 6];
    outputs{30} = [2, 7];
    outputs{31} = [3, 8];
    outputs{32} = [4, 9];
    outputs{33} = [5, 10];
    outputs{34} = [4, 10];
    outputs{35} = [1, 7];
    outputs{36} = [2, 8];
    outputs{37} = [4, 10];

    G2i = mod(sum(InputVec(outputs{CodeNum})), 2);

end

% Генерация начального состояния для G2
function G2InitState = GenG2InitState(CodeNum)
    if CodeNum < 38 || CodeNum > 63
        error("Wrong Arguments");
    end

    OctalInitState = ...
        [0017, 0541, 1714, 1151, 1651, ...
        0103, 0543, 1506, 1065, 1564, ...
        1365, 1541, 1327, 1716, 1635, ...
        1002, 1015, 1666, 0177, 1353, ...
        0426, 0227, 0506, 0336, 1333, ...
        1745];

    NumDiff = CodeNum - 37;
    G2InitState = flip(MakeFull(oct2poly(OctalInitState(NumDiff))));

end


% Расширение полинома до нужного размера
function FullBin = MakeFull(input)
    len = length(input);
    FullBin = input;
    if len < 10
        FullBin = [zeros(1, 10 - len) input];
    end
end

% Выбор отводов регистра
function G2iOuputs = GenG2iOutputs(CodeNum)

    outputs{1}  = [2, 6];
    outputs{2}  = [3, 7];
    outputs{3}  = [4, 8];
    outputs{4}  = [5, 9];
    outputs{5}  = [1, 9];
    outputs{6}  = [2, 10];
    outputs{7}  = [1, 8];
    outputs{8}  = [2, 9];
    outputs{9}  = [3, 10];
    outputs{10} = [2, 3];
    outputs{11} = [3, 4];
    outputs{12} = [5, 6];
    outputs{13} = [6, 7];
    outputs{14} = [7, 8];
    outputs{15} = [8, 9];
    outputs{16} = [9, 10];
    outputs{17} = [1, 4];
    outputs{18} = [2, 5];
    outputs{19} = [3, 6];
    outputs{20} = [4, 7];
    outputs{21} = [5, 8];
    outputs{22} = [6, 9];
    outputs{23} = [1, 3];
    outputs{24} = [4, 6];
    outputs{25} = [5, 7];
    outputs{26} = [6, 8];
    outputs{27} = [7, 9];
    outputs{28} = [8, 10];
    outputs{29} = [1, 6];
    outputs{30} = [2, 7];
    outputs{31} = [3, 8];
    outputs{32} = [4, 9];
    outputs{33} = [5, 10];
    outputs{34} = [4, 10];
    outputs{35} = [1, 7];
    outputs{36} = [2, 8];
    outputs{37} = [4, 10];

    G2iOuputs = outputs{CodeNum};
end