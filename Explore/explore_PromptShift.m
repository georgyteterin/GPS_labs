clear, clc

addpath('../Interfaces/')
addpath('../Signals/')
WorkDir = pwd;
cd('../P-Model');
ReadSignalFromFile = @ReadSignalFromFile;
cd(WorkDir)
%--------Константы--------
NumPeriods = 10000;
R = 2;
CALen = 1023 * R;
Fs = 1023e3 * R;
SigLen = CALen * (NumPeriods + 1);
DetSatNums = 1;
for j_sat_num = DetSatNums
    % Данные из обнаружения
    load("D:\uni\course_5\sem_2\SNS\MATLAB\M-Model\Results_Rate2_NonCoh\Rate2.mat")
    FreqShift = Res.Search.FreqShifts(j_sat_num);
    NumSamplesToSkip = Res.Search.SamplesShifts(j_sat_num);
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
    NumOfNeededSamples = SigLen;
    %----Предварительные-расчеты-----
    CACodeRef = GenCACode(Res.Search.SatNums(j_sat_num));
    CACodeBPSK = CACodeRef*2 - 1;
    CACodeBPSK = repelem(CACodeBPSK, R);
    SignalShifted = ReadSignalFromFile(inFile, NumOfShiftedSamples, NumOfNeededSamples);
    Signal = SignalShifted .* exp(1j * 2 * pi * -FreqShift * (1 : SigLen) / Fs);
    %----Код-----
    CorValsAbs = zeros(1, NumPeriods - 1);
    for j_chip = 1 : NumPeriods - 1
        CurrChip = Signal(( 1 : CALen) + NumSamplesToSkip + CALen * (j_chip - 1));
        CorValsAbs(j_chip)  = abs(sum(CurrChip .* CACodeBPSK));
    end
end