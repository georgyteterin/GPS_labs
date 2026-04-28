clear, clc, close all

load('D:\uni\course_5\sem_2\SNS\MATLAB\P-Model\Results_Rate2_NonCoh\Rate2.mat')
PRes.Search = Res.Search;
PParams = Params;
load('D:\uni\course_5\sem_2\SNS\MATLAB\M-Model\Results_Rate2_NonCoh\Rate2.mat')
MRes.Search = Res.Search;
MParams = Params;
clear Res Params

if isequal(PParams.P10_NonCohSearchSats, MParams.P10_NonCohSearchSats)
    fprintf('======SEARCH====== \n');
    if isequal(fieldnames(PRes.Search), fieldnames(MRes.Search))
        fnames = fieldnames(PRes.Search);
        for j_fname = 1 : length(fnames)    
        if PRes.Search.(fnames{j_fname}) == MRes.Search.(fnames{j_fname})
            fprintf('[%s] matched \n', fnames{j_fname})
        else
            fprintf('[%s] mismatched: \n', fnames{j_fname})
            if length(PRes.Search.(fnames{j_fname})) <= 20
                fprintf('\tP_Model:'); fprintf(' %d', PRes.Search.(fnames{j_fname})); fprintf('\n');
                fprintf('\tM_Model:'); fprintf(' %d', MRes.Search.(fnames{j_fname})); fprintf('\n');
            else 
                fprintf('\tline too long to display \n');
            end
        end
        end
    else
        fprintf('\t There is some problem: .Search have different num of fields \n');
    end
end

