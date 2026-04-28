clear, clc

addpath('../Interfaces/')
addpath('../Signals/')
WorkDir = pwd;
cd('../P-Model');
ReadSignalFromFile = @ReadSignalFromFile;
cd(WorkDir)
%--------Константы--------
NumPeriods = 20;
NumRepeats = NumPeriods + 1;
R = 2;
CALen = 1023;
Fs = 1023e3 * R;
SigLen = CALen * NumRepeats;
FreqShiftMax = 5e3;
FreqStep = 250;
CodeNum = 1 : 20;
%-----Заполнение-структуры----
inFile.Name = '30_08_2018__19_38_33_x02_1ch_16b_15pos_90000ms.dat';
inFile.HeadLenInBytes = 0;
inFile.NumOfChannels = 1;
inFile.ChanNum = 0;
inFile.DataType = 'int16';
inFile.Fs0 = 2*Fs;
inFile.dF = 0;
inFile.FsDown = 1;
inFile.FsUp = 1;
NumOfShiftedSamples = 0;
NumOfNeededSamples = CALen * R * NumRepeats - 1;
%-------------Код-------------
% Peak to Average Ratio
PAR = zeros(1, length(CodeNum));
for j_codenum = 1 : length(CodeNum)
    CACodeRef = GenCACode(CodeNum(j_codenum));
    CACodeBPSK = CACodeRef*2 - 1;
    CACodeBPSK = repelem(CACodeBPSK, R);
    CACodeSig = ReadSignalFromFile(inFile, NumOfShiftedSamples, NumOfNeededSamples);
    
    FreqShifts = (-FreqShiftMax : FreqStep : FreqShiftMax);
    NumShifts = length(FreqShifts);
    CorrVals2d = zeros(NumShifts, CALen);
    for j_shift = 1 : NumShifts
        CACodeRefShifted = CACodeBPSK .* exp(1j * 2 * pi * FreqShifts(j_shift) * (1 : CALen * R) / Fs);
        CorrVals = conv(flip(conj(CACodeSig)), CACodeRefShifted, "valid");
        CorrValsAbs = abs(CorrVals(1 : end - 1));
        CorrValsAbsAcc = zeros(1, CALen);
        % ненавижу reshape
        for j_period = (1 : NumPeriods) -1
            CorrValsAbsAcc = CorrValsAbsAcc + CorrValsAbs((1 : CALen) + CALen*j_period);
        end
        CorrVals2d(j_shift, :) = CorrValsAbsAcc;
    end
    PAR(j_codenum) = max(CorrVals2d, [], "all") / mean(CorrVals2d, "all");
    CorrValsZeroShiftFr = CorrVals2d((NumShifts + 1) /2, :);
    CorrValsZeroShiftT  = CorrVals2d(:, 1);
    %--------Рисовалка-----------
    % figure();
    % surf(CorrVals2d)
    % figure()
    % title("Zero Frequency Shift")
    % stem(CorrValsZeroShiftFr);
    % grid on;
    % figure()
    % title("Zero Time Shift")
    % plot(FreqShifts, CorrValsZeroShiftT);
    % grid on;
end