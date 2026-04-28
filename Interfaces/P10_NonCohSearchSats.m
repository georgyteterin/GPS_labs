function Res = P10_NonCohSearchSats(inRes, Params)
%
% Функция когерентного поиска спутников в файле-записи
%
% Входные переменные
%   inRes - структура с результатами модели, объявленная в Main;
%
% Выходные переменные
%   Res - структура, которая отличается от inRes добавлением нового поля,
%       описание которого дано ниже в коде.

% Пересохранение результатов
    Res = inRes;

%% ИНИЦИАЛИЗАЦИЯ РЕЗУЛЬТАТА
    Search = struct( ...
        'NumSats',       [], ... % Скаляр, количество найденных спутников
        'SatNums',       [], ... % массив 1хNumSats с номерами найденных
            ... % спутников
        'SamplesShifts', [], ... % массив 1хNumSats, каждый элемент -
            ... % количество отсчётов, которые нужно пропустить в файле-
            ... % записи до начала первого периода CA-кода соответствующего
            ... % спутника
        'FreqShifts',    [], ... % массив 1хNumSats со значениями частотных
            ... % сдвигов найденных спутников в Гц
        'CorVals',       [], ... % массив 1хNumSats вещественных значений
            ... % пиков корреляционных функций нормированных на среднее
            ... % значение, по которым были найдены спутники
        'AllCorVals',    zeros(1, 32) ... % массив максимальных значений
            ... % всех корреляцион ных функций
    );

%% УСТАНОВКА ПАРАМЕТРОВ
    % Количество периодов, учитываемых при обнаружении.
        NumCA2Search = Params.P10_NonCohSearchSats.NumCA2Search;

    % Массив центральных частот анализируемых диапазонов, Гц
        CentralFreqs = Params.P10_NonCohSearchSats.CentralFreqs;

    % Порог обнаружения
        SearchThreshold = Params.P10_NonCohSearchSats.SearchThreshold;

%% СОХРАНЕНИЕ ПАРАМЕТРОВ
    Search.NumCA2Search    = NumCA2Search;
    Search.CentralFreqs    = CentralFreqs;
    Search.SearchThreshold = SearchThreshold;

%% РАСЧЁТ ПАРАМЕТРОВ
    % Количество рассматрвиаемых частотных диапазонов
        NumCFreqs = length(CentralFreqs);

    % Длина CA-кода с учётом частоты дискретизации
        CALen = 1023 * Res.File.R;

%% ОСНОВНАЯ ЧАСТЬ ФУНКЦИИ
%----------Константы---------
CodeNum = 1 : 32;
LenCodeNum = length(CodeNum);
%-------Основная-часть-------

PAR = zeros(1, length(CodeNum));
for j_codenum = 1 : LenCodeNum
    CACodeRef = GenCACode(CodeNum(j_codenum));
    CACodeBPSK = CACodeRef*2 - 1;
    CACodeBPSK = repelem(CACodeBPSK, R);
    CACodeSig = ReadSignalFromFile(inFile, NumOfShiftedSamples, NumOfNeededSamples);
    
    FreqShifts = (-FreqShiftMax : FreqStep : FreqShiftMax);
    NumShifts = length(FreqShifts);
    CorrVals2d = zeros(NumShifts, CALen);
    for j_shift = 1 : NumShifts
        CACodeRefShifted = CACodeBPSK .* exp(1j * 2 * pi * FreqShifts(j_shift) * (1 : CALen * R) / Fs);
        CorrVals = conv(flip(conj(CACodeSig)), CACodeRefShifted, "valid");
        CorrValsAbs = abs(CorrVals(1 : end - 1));
        CorrValsAbsAcc = zeros(1, CALen);
        % ненавижу reshape
        for j_period = (1 : NumPeriods) -1
            CorrValsAbsAcc = CorrValsAbsAcc + CorrValsAbs((1 : CALen) + CALen*j_period);
        end
        CorrVals2d(j_shift, :) = CorrValsAbsAcc;
    end
    PAR(j_codenum) = max(CorrVals2d, [], "all") / mean(CorrVals2d, "all");
end

end