clear, clc, close all

load('D:\uni\course_5\sem_2\SNS\MATLAB\P-Model\Results_Rate2_NonCoh\Rate2.mat')
pRes = Res;
pParams = Params;
load('D:\uni\course_5\sem_2\SNS\MATLAB\M-Model\Results_Rate2_NonCoh\Rate2.mat')
mRes = Res;
mParams = Params;
clear Res Params

pBits = pRes.Demod.Bits;
mBits = mRes.Demod.Bits;

for j_sat = 1 : 10
    mBitsCurSat = mBits{j_sat};
    pBitsCurSat = pBits{j_sat};

    endIdx = min(length(mBitsCurSat), length(pBitsCurSat));
    Inds = 1 : endIdx;
    if isequal(mBitsCurSat(Inds), mBitsCurSat(Inds))
        fprintf("bits for %i sat are equal\n", j_sat);
    else
        fprintf("bits for %i sat are not equal\n", j_sat);
    end
end