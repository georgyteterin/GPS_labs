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
    NumOfShiftedSamples = 0;
    NumOfNeededSamples = CALen * Res.File.R ...
        * Params.P10_NonCohSearchSats.NumCA2Search - 1;
%-------Основная-часть-------
    Signal = ReadSignalFromFile(Res.File, NumOfShiftedSamples, NumOfNeededSamples);
    [SamplesShiftsFull, FreqShiftsPos] = deal(zeros(1, LenCodeNum));
    for j_codenum = 1 : LenCodeNum
        CACode = GenCACode(CodeNum(j_codenum));
        CACodeBPSK = CACode*2 - 1;
        CACodeBPSK = repelem(CACodeBPSK, Res.File.R);
        
        CorrVals2d = zeros(NumCFreqs, CALen);
        for j_freq = 1 : NumCFreqs
            CACodeShifted = CACodeBPSK .* exp(1j * 2 * pi * CentralFreqs(j_freq) * (1 : CALen) / Params.Main.Fs0);
            CorrVals = conv(Signal, flip(conj(CACodeShifted)), "valid");
            CorrValsAbs = abs(CorrVals(1 : end - 1));
            CorrValsAbsAcc = zeros(1, CALen);
            % TODO: не учитывать период без пика!
            for j_period = (1 : NumCA2Search) -1
                CorrValsAbsAcc = CorrValsAbsAcc + CorrValsAbs((1 : CALen) + CALen*j_period);
            end
            % TODO: рисовалка
            CorrVals2d(j_freq, :) = CorrValsAbsAcc;
        end
        % TODO: находить сдвиг как позицию первого пика
        [~, SamplesShiftsFull(j_codenum)] = max(max(CorrVals2d, [], 1));
        [~, FreqShiftsPos(j_codenum)] = max(max(CorrVals2d, [], 2));
        Search.AllCorVals(j_codenum) = max(CorrVals2d, [], "all") / mean(CorrVals2d, "all");
    end

    SatNums = find(Search.AllCorVals > SearchThreshold);
    Search.NumSats = length(SatNums);
    [Search.CorVals, DescendingInds] = sort(Search.AllCorVals(SatNums), 'descend');
    Search.SatNums = SatNums(DescendingInds);
    Search.SamplesShifts = SamplesShiftsFull(Search.SatNums) - 1;
    Search.FreqShifts = CentralFreqs(FreqShiftsPos(Search.SatNums));

    Res.Search = Search;

% Сохранение результатов
    save(Params.Main.SaveFileName, 'Res', 'Params');
end