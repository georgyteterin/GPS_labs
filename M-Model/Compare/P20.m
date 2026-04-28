clear, clc, close all

load('D:\uni\course_5\sem_2\SNS\MATLAB\P-Model\Results_Rate2_NonCoh\Rate2.mat')
pRes = Res;
pParams = Params;
load('D:\uni\course_5\sem_2\SNS\MATLAB\M-Model\Results_Rate2_NonCoh\Rate2.mat')
mRes = Res;
mParams = Params;
clear Res Params

fNames = fieldnames(mRes.BitSync);

for j_field = fNames'
    smpl = mRes.BitSync.(string(j_field));
    if size(smpl, 1) ~= 1
        smpl = smpl.';
    end
    fprintf("%d ", mRes.BitSync.(string(j_field)))
    fprintf("\n")
end