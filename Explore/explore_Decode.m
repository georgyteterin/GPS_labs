clear, clc

load("D:\uni\course_5\sem_2\SNS\MATLAB\M-Model\Results_Rate2_NonCoh\Rate2.mat")

AllBits = Res.Demod.Bits;
NumSats = size(AllBits, 1);
isWorth = Res.SubFrames.isSubFrameSync;
BitSeqNum = Res.SubFrames.BitSeqNum;
BitShift = Res.SubFrames.BitShift;
NumBitsPerExtrSF = 32; % 30 бит в подкадре
NumExtraBits = 2;

for j_sat = 1 : NumSats
    if isWorth(j_sat)
        Bits = AllBits{j_sat}(BitSeqNum(j_sat), :);
        NumBits = size(Bits, 2);
        NumBits2Trunc = mod(NumBits - BitShift(j_sat) + NumExtraBits, NumBitsPerExtrSF);
        % Проверить, мб не попадаешь в синхру
        SyncBitsMinusTwo = Bits(BitShift(j_sat) - NumExtraBits: end - NumBits2Trunc);

        % Задать сетку разметки
    end
end

function dataBits = decode(CodeWord)
    
end