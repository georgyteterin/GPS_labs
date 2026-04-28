clear, clc, close all

addpath('../Interfaces/')
%--------Константы--------
NumPeriods = 5;
NumRepeats = NumPeriods + 1;
CALen = 1023;
Fs = 1023e3;
SigLen = CALen * NumRepeats;
FreqShiftMax = 5e3;
FreqStep = 250;
%-----------Код-----------
CACodeRef = GenCACode(1);
CACodeBPSK = CACodeRef*2 - 1;
CACodeSig = repmat(CACodeBPSK, 1, NumRepeats);
FreqShifts = (-FreqShiftMax : FreqStep : FreqShiftMax) + FreqStep / 2;
NumShifts = length(FreqShifts);
CorrVals2d = zeros(NumShifts, CALen);
for j_shift = 1 : NumShifts
    CACodeRefShifted = CACodeRef .* exp(1j * 2 * pi * FreqShifts(j_shift) * (1 : CALen) / Fs);
    CorrVals = conv(flip(conj(CACodeSig)), CACodeRefShifted, "valid");
    CorrValsAbs = abs(CorrVals(1 : end - 1));
    CorrValsAbsAcc = zeros(1, CALen);
    % ненавижу reshape
    for j_period = (1 : NumPeriods) -1
        CorrValsAbsAcc = CorrValsAbsAcc + CorrValsAbs((1 : CALen) + CALen*j_period);
    end
    CorrVals2d(j_shift, :) = CorrValsAbsAcc;
end
CorrValsZeroShiftFr = CorrVals2d((NumShifts + 1) /2, :);
CorrValsZeroShiftT  = CorrVals2d(:, 1);
%--------Рисовалка-----------
figure();
surf(CorrVals2d)
figure()
title("Zero Frequency Shift")
stem(CorrValsZeroShiftFr);
grid on;
figure()
title("Zero Time Shift")
plot(FreqShifts, CorrValsZeroShiftT);
grid on;