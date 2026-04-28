clear, clc, close all

addpath('../Interfaces/')
%--------Константы--------
NumPeriods = 5;
NumRepeats = NumPeriods + 1;
CALen = 1023;
FreqShiftMax = 5e3;
%-----------Код-----------
CACode = GenCACode(1);
CACodeBPSK = CACode*2 - 1;
CACodeSig = repmat(CACodeBPSK, 1, NumRepeats);

CorrVals = conv(flip(conj(CACodeSig)), CACodeBPSK, "valid");
CorrValsAbs = abs(CorrVals(1 : end - 1));
CorrValsAbsAcc = zeros(1, CALen);
% ненавижу reshape
for j_period = (1 : NumPeriods) -1
    CorrValsAbsAcc = CorrValsAbsAcc + CorrValsAbs((1 : CALen) + CALen*j_period);
end
%--------Рисовалка-----------
figure();
stem(CorrValsAbsAcc)
grid on;