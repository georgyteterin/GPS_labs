function Res = P20_NonCohTrackSatsAndBitSync(inRes, Params)
%
% Функция некогерентного трекинга спутников и битовой синхронизации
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
    Track = struct( ...
        'SamplesShifts', {cell(Res.Search.NumSats, 1)}, ... 
        'CorVals',       {cell(Res.Search.NumSats, 1)} ...
    );
    % Каждая ячейка cell-массивов SamplesShifts и CorVals является массивом
    %   1xN, где N - количество периодов CA-кода соответствующего спутника,
    %   найденных в файле-записи (N может быть разным для разных
    %   спутников).
    % Каждый элемент массива SamplesShifts{k} - количество отсчётов,
    %   которые надо пропустить в файле-записи до начала соответствующего
    %   периода CA-кода.
    % Каждый элемент массива CorVals{k} - комплексное значение корреляции
    %   части сигнала, содержащей соответствующий период CA-кода, с опорным
    %   сигналом. Значения промт-корреляции.

    BitSync = struct( ...
        'CAShifts', zeros(Res.Search.NumSats, 1), ... 
        'Cors', zeros(Res.Search.NumSats, 20) ...
    );
    % Каждый элемент массива CAShifts - количество периодов CA-кода,
    %   которые надо пропустить до начала бита.
    % Каждая строка массива Cors - корреляции, по позиции минимума которых
    %   определяется битовая синхронизация.

%% УСТАНОВКА ПАРАМЕТРОВ
    % Количество периодов CA-кода между соседними синхронизациями по
    % времени (NumCA2NextSync >= 1, NumCA2NextSync = 1 - синхронизация для
    % каждого CA-кода)
        NumCA2NextSync = Params.P20_NonCohTrackSatsAndBitSync.NumCA2NextSync;

    % Половина количества дополнительных периодов CA-кода, используемых для
    % синхронизации по времени
        HalfNumCA4Sync = Params.P20_NonCohTrackSatsAndBitSync.HalfNumCA4Sync;

    % Количество учитываемых значений задержки/набега синхронизации по
    % времени
        HalfCorLen = Params.P20_NonCohTrackSatsAndBitSync.HalfCorLen;

    % Период, с которым производится отображение числа обработанных
    % CA-кодов
        NumCA2Disp = Params.P20_NonCohTrackSatsAndBitSync.NumCA2Disp;

    % Максимальное число обрабатываемых CA-кодов (inf - до конца файла!)
        MaxNumCA2Process = Params.P20_NonCohTrackSatsAndBitSync.MaxNumCA2Process;

    % Количество бит, используемых для битовой синхронизации
        NBits4Sync = Params.P20_NonCohTrackSatsAndBitSync.NBits4Sync;

%% СОХРАНЕНИЕ ПАРАМЕТРОВ
    Track.NumCA2NextSync   = NumCA2NextSync;
    Track.HalfNumCA4Sync   = HalfNumCA4Sync;
    Track.HalfCorLen       = HalfCorLen;
    Track.MaxNumCA2Process = MaxNumCA2Process;

    BitSync.NBits4Sync     = NBits4Sync;

%% РАСЧЁТ ПАРАМЕТРОВ
    % Длина CA-кода с учётом частоты дискретизации
        CALen = 1023 * Res.File.R;

    % Количество периодов CA-кода, приходящихся на один бит
        CAPerBit = 20;
%% ОСНОВНАЯ ЧАСТЬ ФУНКЦИИ - ТРЕКИНГ
    % Строка состояния
        fprintf('%s Трекинг спутников\n', datestr(now));
    for j_sat = 1:Res.Search.NumSats
        % Строка состояния
            fprintf('%s     Трекинг спутника №%02d (%d из %d) ...\n', ...
                datestr(now), Res.Search.SatNums(j_sat), j_sat, ...
                Res.Search.NumSats);
        % Подготовка данных
            NumOfShiftedSamples = Res.Search.SamplesShifts(j_sat);
            if MaxNumCA2Process == Inf
                MaxNumCA2Process = floor(...
                    (Res.File.SamplesLen - NumOfShiftedSamples) / CALen);
            end
            CurrSatSamplesShifts = zeros(1, MaxNumCA2Process);
            PCorVals = zeros(1, MaxNumCA2Process);
            NumOfNeededSamples = CALen * MaxNumCA2Process;
            FreqShift = Res.Search.FreqShifts(j_sat);
        % Чтение файла
            InFile = Res.File;
            InFile.dF = FreqShift;
            Signal = ReadSignalFromFile(...
                InFile,...
                NumOfShiftedSamples, ...
                NumOfNeededSamples...
                );
            SigLen = length(Signal);
        % Подготовка сигнала
            CACodeRef = GenCACode(Res.Search.SatNums(j_sat));
            CACodeBPSK = CACodeRef*2 - 1;
            CACodeBPSK = repelem(CACodeBPSK, Res.File.R);
        % Обработка
            ChipCounter = 0;
            idx = 0;
            Offset = 0;
            NumCorVals = floor(MaxNumCA2Process / NumCA2NextSync);
            AbsPromptCorVals = zeros(1, MaxNumCA2Process - 1);
            [EarlyCorVals, LateCorVals] = deal(zeros(1, NumCorVals - 1));
            for j_chip = 1 : MaxNumCA2Process - 1

                Window = Signal(...
                    ( 0 : CALen + 1) + ...
                    CALen * (j_chip - 1) + ...
                    Offset ...
                    +1);

                ChipPrompt = Window((1 : CALen) + 1);
                PCorVals(j_chip) = sum(ChipPrompt .* CACodeBPSK);
                AbsPromptCorVals(j_chip)  = abs(PCorVals(j_chip));
            
                if ChipCounter == NumCA2NextSync
                    ChipCounter = 0;
                    idx = idx + 1;
                    ChipEarly = Window((1 : CALen) + 0);
                    ChipLate = Window((1 : CALen) + 2);
                    
                    EarlyCorVals(idx) = abs(sum(ChipEarly .* CACodeBPSK));
                    LateCorVals(idx) = abs(sum(ChipLate .* CACodeBPSK));
            
                    if LateCorVals(idx) > AbsPromptCorVals(j_chip)
                        Offset = Offset + 1;
                    elseif EarlyCorVals(idx) > AbsPromptCorVals(j_chip)
                        Offset = Offset - 1;
                    end
                    if idx == 1
                        CurrSatSamplesShifts(idx) = NumOfShiftedSamples; 
                    else 
                        CurrSatSamplesShifts(idx) = 2*CurrSatSamplesShifts(idx - 1) + Offset;
                    end
                end
                ChipCounter = ChipCounter + 1;
            end
        %
            Track.SamplesShifts{j_sat} = CurrSatSamplesShifts;
            Track.CorVals{j_sat} = PCorVals;
            % plot(diff(angle(dP))) -- чтобы не забыть
        % Строка состояния
            fprintf('%s         Завершено.\n', datestr(now));
    end    
    % Добавим новое поле с результатами в Res
        Res.Track = Track;

    % Строка состояния
        fprintf('%s     Завершено.\n', datestr(now));    

%% ОСНОВНАЯ ЧАСТЬ ФУНКЦИИ - БИТОВАЯ СИНХРОНИЗАЦИЯ
    CAShifts = zeros(Res.Search.NumSats, 1);
    Cors = zeros(Res.Search.NumSats, CAPerBit);
    for j_sat = 1 : Res.Search.NumSats

        PCorVals = Track.CorVals{j_sat};
        dP = zeros(length(PCorVals) - 1, 1);
        for j = 2 : length(PCorVals)
            dP(j) = PCorVals(j)*conj(PCorVals(j - 1));
        end
        
        dPTrunc = dP(1 : end - mod(length(dP), CAPerBit));
        dPperBit = reshape(dPTrunc, CAPerBit, []).';
        Cors(j_sat, :) = abs(sum(dPperBit, 1));
        [~, CAShifts(j_sat)] = min(Cors(j_sat, :));
    end
    BitSync.CAShifts = CAShifts;
    BitSync.Cors = Cors;
    Res.BitSync = BitSync;
    



    