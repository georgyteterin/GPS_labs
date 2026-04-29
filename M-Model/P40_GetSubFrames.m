function Res = P40_GetSubFrames(inRes, Params)
% Функция некогерентного трекинга спутников и битовой синхронизации
%
% Входные переменные:
%   inRes - структура с результатами модели;
%   Params - параметры моделирования.
    Res = inRes;

%% ИНИЦИАЛИЗАЦИЯ РЕЗУЛЬТАТА
    SubFrames = struct( ...
        'isSubFrameSync', zeros(Res.Search.NumSats, 1), ... 
        'BitSeqNum',      zeros(Res.Search.NumSats, 1), ...
        'BitShift',       zeros(Res.Search.NumSats, 1), ...
        'Words',          {cell(Res.Search.NumSats, 1)} ...
    );

%% УСТАНОВКА ПАРАМЕТРОВ
    isDraw = Params.Main.isDraw;
    SaveDirName = Params.Main.SaveDirName;

    fprintf('%s Подкадровая синхронизация и декодирование слов ...\n', datetime("now"));

%% ОСНОВНАЯ ЧАСТЬ ФУНКЦИИ - ЦИКЛ ПО НАЙДЕННЫМ СПУТНИКАМ
    for k = 1 : Res.Search.NumSats
        % Выделение демодулированных битовых последовательностей спутника
        Bits = Res.Demod.Bits{k};
        
        % Поиск начала подкадра с использованием корреляционного метода
        [isSFSyncOk, BitSeqNum, BitShift] = ...
            SubFrameSync(Bits, isDraw, SaveDirName, Res.Search.SatNums(k));
            
        SubFrames.isSubFrameSync(k) = isSFSyncOk;
        SubFrames.BitSeqNum(k)      = BitSeqNum;
        SubFrames.BitShift(k)       = BitShift;

        if ~isSFSyncOk, continue; end

        % Работаем с выбранной последовательностью
        CurrentBits = Bits(BitSeqNum, :);

        % Синхронизация: оставляем 2 бита предыдущего слова (для алгоритма CRC)
        % Если BitShift = 1 или 2, дополняем начало нулями
        P1 = BitShift - 2 + 1;
        if P1 < 1
            CurrentBits = [zeros(1, 1 - P1), CurrentBits]; 
            P1 = 1;
        end
        BitsSync = CurrentBits(P1 : end);

        % Выделение и декодирование слов (CRC + снятие инверсии)
        SubFrames.Words{k} = CheckFrames(BitsSync);
    end

    Res.SubFrames = SubFrames;
    fprintf('%s     Завершено.\n', datetime("now"));
end

function Words = CheckFrames(Bits)
% Из битового потока выделяются подкадры и проверяется CRC каждого слова
    SFLen   = 300;
    WordLen = 30;
    
    % Число подкадров (начиная с 3-го бита, так как 1 и 2 — история)
    NumSFs = floor(length(Bits(3:end)) / SFLen);
    Words = cell(NumSFs, 10);
    
    % Ограничиваем поток для удобства индексации
    Bits = Bits(1 : NumSFs * SFLen + 2);

    for sfIdx = 1 : NumSFs
        % Срез подкадра + 2 бита истории
        SF = Bits((1 : SFLen+2) + (sfIdx-1) * SFLen);
        
        for wIdx = 1 : 10
            % Окно слова: 2 бита истории + 30 бит самого слова
            EWord = SF((1 : WordLen+2) + (wIdx-1) * WordLen);
            
            % Проверка контрольной суммы
            [isOk, DWord] = CheckCRC(EWord);
            if isOk
                Words{sfIdx, wIdx} = DWord;
            end
        end
    end
end

function [isOk, BitSeqNum, BitShift] = SubFrameSync(Bits, isDraw, SaveDirName, SatNum)
% Функция поиска начала подкадра методом накопления корреляции
    BitSeqNum = 1;
    BitShift = 0;
    NumBitsSeqs = size(Bits, 1);
    BitSeqLen   = size(Bits, 2);
    SFLen = 300;

    % Преамбула GPS L1 C/A: [1 0 0 0 1 0 1 1]
    refSeq = [1 0 0 0 1 0 1 1];
    refSeq = 1 - 2*refSeq; % Перевод в формат +1/-1
    refSeqLen = length(refSeq);

    % Длина результата корреляции 'valid'
    CorLen = BitSeqLen - refSeqLen + 1;
    % Сколько полных периодов (300 бит) можем накопить
    NumAccPers = floor(CorLen / SFLen);
    
    % Порог (96% от максимально возможной корреляции при накоплении)
    Threshold = refSeqLen * NumAccPers * 0.96;

    Metrics = zeros(NumBitsSeqs, 1);
    MetricsInds = zeros(NumBitsSeqs, 1);

    for k = 1 : NumBitsSeqs
        % Вычисляем корреляцию через свертку
        CorRes = conv(1 - 2*Bits(k, :), fliplr(refSeq), 'valid');
        
        % Берем только ту часть, которая кратна SFLen
        CurrentCorAcc = CorRes(1 : NumAccPers * SFLen);
        
        % Накопление по периодам 300 бит (reshape + sum abs)
        % abs позволяет находить преамбулу даже при инверсии фазы
        CorResAccMtrx = reshape(CurrentCorAcc, SFLen, []);
        CorResAccSum = sum(abs(CorResAccMtrx), 2);
        
        [Metrics(k), MetricsInds(k)] = max(CorResAccSum);
    end

    % Проверка превышения порога
    isThresholdExceeded = Metrics >= Threshold;
    isOk = any(isThresholdExceeded);

    if ~isOk, return; end

    % Выбор лучшей последовательности
    if sum(isThresholdExceeded) > 1
        [~, BitSeqNum] = max(Metrics);
    else
        BitSeqNum = find(isThresholdExceeded == 1);
    end
    
    % BitShift — позиция (индекс MATLAB), где начинается преамбула
    BitShift = MetricsInds(BitSeqNum) - 1;
end

function [isOk, DWord] = CheckCRC(EWord)
% Проверка CRC слова GPS (согласно IS-GPS-200)
    % Разделение на компоненты
    D29Prev = EWord(1);
    D30Prev = EWord(2);
    SysBitsD = EWord(3 : 26);     % 24 бита данных
    rxParityBits = EWord(27 : 32); % 6 бит четности

    % Устранение инверсии данных с помощью последнего бита предыдущего слова
    % (Критически важный шаг для получения корректных битов данных)
    SysBitsd = mod(SysBitsD + D30Prev, 2);
    DWord = SysBitsd;

    % Вычисление проверочных бит (уравнения из стандарта)
    p = zeros(1, 6);
    p(1) = D29Prev + sum(SysBitsd([1 2 3 5 6 10 11 12 13 14 17 18 20 23]));
    p(2) = D30Prev + sum(SysBitsd([2 3 4 6 7 11 12 13 14 15 18 19 21 24]));
    p(3) = D29Prev + sum(SysBitsd([1 3 4 5 7 8 12 13 14 15 16 19 20 22]));
    p(4) = D30Prev + sum(SysBitsd([2 4 5 6 8 9 13 14 15 16 17 20 21 23]));
    p(5) = D30Prev + sum(SysBitsd([1 3 5 6 7 9 10 14 15 16 17 18 21 22 24]));
    p(6) = D29Prev + sum(SysBitsd([3 5 6 8 9 10 11 13 15 19 22 23 24]));
    
    refParityBits = mod(p, 2);
    
    % Сравнение рассчитанной и полученной четности
    isOk = isequal(rxParityBits, refParityBits);
end