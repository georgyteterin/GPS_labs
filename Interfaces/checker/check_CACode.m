clear, clc, close all

WorkingDir = pwd;
cd('D:\uni\course_5\sem_2\SNS\MATLAB\Interfaces');
MyFunc = @GenCACode;
cd('D:\uni\course_5\sem_2\SNS\MATLAB\P-Model');
RefFunc = @GenCACode;
cd(WorkingDir);
NumErr =  0;
for j_sig = 1 : 63
    MyRes  = MyFunc(j_sig);
    RefRes = RefFunc(j_sig);
    if MyRes == RefRes
        % fprintf('[%2d]: Function does work correctly! \n', j_sig)
    else
        fprintf('[%2d]: Function does NOT work correctly! \n', j_sig)
        NumErr = NumErr + 1;
    end
end

fprintf('Number of errors: %2d \n', NumErr)