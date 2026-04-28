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
FreqShift = 1000;
CodeNum = 3;
StepS = 400e-3;
StepSamples = ceil(StepS * Fs);
NumSampleShifts = 40;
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
NumOfNeededSamples = (CALen * R * NumRepeats + StepSamples) * (NumSampleShifts + 1);
%----Код-----
CACodeRef = GenCACode(CodeNum);
CACodeBPSK = CACodeRef*2 - 1;
CACodeBPSK = repelem(CACodeBPSK, R);
Signal = ReadSignalFromFile(inFile, NumOfShiftedSamples, NumOfNeededSamples);
CACodeRefShifted = CACodeBPSK .* exp(1j * 2 * pi * FreqShift * (1 : CALen * R) / Fs);
CurSigLen = CALen * R * NumRepeats - 1;
CorVals2d = zeros(NumSampleShifts, CALen*R);
StartPos = 1;
for j_sshift = 1 : NumSampleShifts
    StartPos = StartPos + CurSigLen + StepSamples;
    CurSig = Signal(StartPos : StartPos + CurSigLen);
    CorrVals = conv(CurSig, flip(conj(CACodeRefShifted)), "valid");
    CorrValsAbs = abs(CorrVals(1 : end - 1));
    CorrValsAbsAcc = zeros(1, CALen*R);
    % ненавижу reshape
    for j_period = (1 : NumPeriods) -1
        CorrValsAbsAcc = CorrValsAbsAcc + CorrValsAbs((1 : CALen * R) + CALen*R*j_period);
    end
    CorVals2d(j_sshift, :) = CorrValsAbsAcc;
end

surf(CorVals2d)
% xlim([750, 1000])
xlabel('TimeShift')
ylabel('Samples Slice')
