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
DetSatNum = 1;
% Данные из обнаружения
load("D:\uni\course_5\sem_2\SNS\MATLAB\M-Model\Results_Rate2_NonCoh\Rate2.mat")
FreqShift = Res.Search.FreqShifts(DetSatNum);
NumSamplesToSkip = Res.Search.SamplesShifts(DetSatNum);
%-----Заполнение-структуры----
inFile.Name = '30_08_2018__19_38_33_x02_1ch_16b_15pos_90000ms.dat';
inFile.HeadLenInBytes = 0;
inFile.NumOfChannels = 1;
inFile.ChanNum = 0;
inFile.DataType = 'int16';
inFile.Fs0 = 2*Fs;
inFile.dF = FreqShift;
inFile.FsDown = 1;
inFile.FsUp = 1;
NumOfShiftedSamples = 0;
NumOfNeededSamples = SigLen;
%----Предварительные-расчеты-----
CACodeRef = GenCACode(Res.Search.SatNums(DetSatNum));
CACodeBPSK = CACodeRef*2 - 1;
CACodeBPSK = repelem(CACodeBPSK, R);
Signal = ReadSignalFromFile(inFile, NumOfShiftedSamples, NumOfNeededSamples);
% 100мс в отсчетах
NumSamplesToTrack = 100 * R; % при R = 1 FS 1 CACode в 1мс
NumCorVals = NumPeriods / NumSamplesToTrack;
%----Код-----
ChipCounter = 0;
idx = 0;
Offset = 0;
PromptCorVals = zeros(1, NumPeriods - 1);
[EarlyCorVals, LateCorVals] = deal(zeros(1, NumCorVals - 1));
for j_chip = 1 : NumPeriods - 1

    Window = Signal(...
        ( 0 : CALen + 1) + ...
        CALen * (j_chip - 1) + ...
        Offset ...
        +1);

    ChipPrompt = Window((1 : CALen) + 1);
    PromptCorVals(j_chip)  = abs(sum(ChipPrompt .* CACodeBPSK));

    if ChipCounter == NumSamplesToTrack
        ChipCounter = 0;
        idx = idx + 1;
        ChipEarly = Window((1 : CALen) + 0);
        ChipLate = Window((1 : CALen) + 2);
        
        EarlyCorVals(idx) = abs(sum(ChipEarly .* CACodeBPSK));
        LateCorVals(idx) = abs(sum(ChipLate .* CACodeBPSK));

        % if LateCorVals(idx) > PromptCorVals(j_chip)
        %     Offset = Offset + 1;
        % elseif EarlyCorVals(idx) > PromptCorVals(j_chip)
        %     Offset = Offset - 1;
        % end
        % if idx == 1
        %     CurrSatSamplesShifts(idx) = NumOfShiftedSamples; 
        % else 
        %     CurrSatSamplesShifts(idx) = 2*CurrSatSamplesShifts(idx - 1) + Offset;
        % end
    end
    ChipCounter = ChipCounter + 1;
end