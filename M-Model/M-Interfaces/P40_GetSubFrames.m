function Res = P40_GetSubFrames(inRes, Params)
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
    SubFrames = struct( ...
        'isSubFrameSync', zeros(Res.Search.NumSats, 1), ... 
        'BitSeqNum',      zeros(Res.Search.NumSats, 1), ...
        'BitShift',       zeros(Res.Search.NumSats, 1), ...
        'Words',          {cell(Res.Search.NumSats, 1)} ...
    );
    % Каждый элемент массива isSubFrameSync - флаг успешности подкадровой
    %   синхронизации.
    % Каждый элемент массива BitSeqNum - номер битового потока, в котором
    %   удалось выполнить синхронизацию с началом подкадра.
    % Каждый элемент массива BitShift - количество бит, которые надо
    %   пропустить от начала битового потока до начала первого подкадра.
    % Каждая ячейка cell-массива Words - cell-массив (Nx10), где N -
    %   количество обработанных подкадров, каждая ячейка - массив 1х24 бит
    %   декодированного слова, если CRC сошлось, и пустой массив, если CRC
    %   не сошлось.

%% УСТАНОВКА ПАРАМЕТРОВ
NumSats = Res.Search.NumSats;

%% РАСЧЁТ ПАРАМЕТРОВ

%% ОСНОВНАЯ ЧАСТЬ ФУНКЦИИ - ЦИКЛ ПО НАЙДЕННЫМ СПУТНИКАМ

for j_sat = 1 : NumSats
    
    inBits = Res.Demod.Bits{j_sat};

    [isOk, BitSeqNum, BitShift] = SubFrameSync(inBits, false);
    
    Words = [];
    if isOk
        % Берем -1 т.к. нам нужны последние 2 бита предыдущего "слова"
        inBitsSync = inBits(BitSeqNum, BitShift - 1 : end);
        Words = CheckFrames(inBitsSync);
    end
    
    % ЗАПИСЬ В СТРУКТУРУ
    [SubFrames.isSubFrameSync(j_sat, 1),...
     SubFrames.BitSeqNum(j_sat, 1),...
     SubFrames.BitShift(j_sat, 1), ...
     SubFrames.Words{j_sat, 1}] = deal(isOk, BitSeqNum, BitShift, Words);
end

Res.SubFrames = SubFrames;

end

function Words = CheckFrames(Bits)
%
% Из битового потока выделяются все возможные кадры, в каждом кадре
% проверяется CRC каждого слова, если CRC сошлось, то сохраняется
% декодированное слово, в противном случае сохраняется пустой массив
    WordInds = 1 : 24;
    ParityInds = 25 : 30;
    
    D25_inds = [1, 2, 3, 5, 6, 10, 11, 12, 13, 14, 17, 18, 20, 23];
    D26_inds = D25_inds + 1;
    D27_inds = [1, 3, 4, 5, 7, 8, 12, 13, 14, 15, 16, 19, 20, 22];
    D28_inds = D27_inds + 1;
    D29_inds = [1, 3, 5, 6, 7, 9, 10, 14, 15, 16, 17, 18, 21, 22, 24];
    D30_inds = [3, 5, 6, 8, 9, 10, 11, 13, 15, 19, 22, 23, 24];
    ParityIndsMtrx = zeros(length(ParityInds), length(WordInds));

    [ParityIndsMtrx(1, D25_inds), ...
     ParityIndsMtrx(2, D26_inds), ...
     ParityIndsMtrx(3, D27_inds), ...
     ParityIndsMtrx(4, D28_inds), ...
     ParityIndsMtrx(5, D29_inds), ...
     ParityIndsMtrx(6, D30_inds)] = deal(1);

    inBitsLen = length(Bits);
    NumBitsPerWord = 30; 
    NumWordsPerSf = 10;
    NumBitsPerSf = NumWordsPerSf * NumBitsPerWord;
    NumExtraBits = 2;
    NumSf = floor((inBitsLen - NumExtraBits)/NumBitsPerSf);
    Words = cell(NumSf, NumWordsPerSf);
    
    StartIdx = 1;
    EndIdx = NumBitsPerWord + NumExtraBits;
    WordsCntr = 0;
    SfCntr = 1;

    while inBitsLen > EndIdx
        SfCntr = SfCntr + floor(WordsCntr / NumWordsPerSf);
        if SfCntr > NumSf
            break
        end
        WordsCntr = mod(WordsCntr, NumWordsPerSf) + 1;
        Window = Bits(StartIdx : EndIdx);
        D_vec = zeros(1, NumBitsPerWord);

        D29_prev = Window(1);
        D30_prev = Window(2);
        MultVector = [...
            D29_prev, D30_prev,...
            D29_prev, D30_prev,...
            D30_prev, D29_prev];
        d_vec = Window(1 + NumExtraBits : end);
        D_vec(1, WordInds) = bitxor(Window(WordInds + NumExtraBits), D30_prev);
        % P*v.' дает сумму значений вектора v на позициях, записанных в
        % строках матрицы P
        D_vec(1, ParityInds) = bitxor(...
                mod(ParityIndsMtrx * d_vec(WordInds).', 2).', ...
                MultVector);

       if D_vec(1, ParityInds) == d_vec(1, ParityInds)
           Words{SfCntr, WordsCntr} = D_vec(1, WordInds);
       end
        

        % СДВИГ ОКНА
        StartIdx = EndIdx - NumExtraBits + 1;
        EndIdx = EndIdx + NumBitsPerWord; 
    end

end

function [isOk, BitSeqNum, BitShift] = SubFrameSync(Bits, isDraw)
%
% Функция подкадровой синхронизации
%
% isOk      - флаг, указывающий, найдена синхронизация или нет, причём она
%   должна быть найдена только один раз!
% BitSeqNum - номер битовой последовательности, для которой найдена
%   синхронизация. т.е. последовательности, с которой надо дальше работать.
% BitShift  - количество бит, которые нужно пропустить в битовой
%   последовательности до начала подкадра.
    SubFrameLenBits = 300; 
    Preamble    = [1 0 0 0 1 0 1 1];
    InvPreamble = [0 1 1 1 0 1 0 0];
    Preambles = [Preamble; InvPreamble].';
    MetricTreshold = 3;

    [BitShift, isOk, BitSeqNum] = deal(0);

    BitsCurSat = [Bits; (-1)*(Bits - 1)];
    NumStreams = size(BitsCurSat, 1);

    for j_stream = 1 : NumStreams
        for j_preamble = Preambles
            PossibleInds = strfind(BitsCurSat(j_stream, :), transpose(j_preamble)) - 1;
            if ~isempty(PossibleInds)
                for j_entry = PossibleInds
                    metric = sum(ismember(PossibleInds, ...
                                        [j_entry + 1*SubFrameLenBits...
                                         j_entry + 2*SubFrameLenBits...
                                         j_entry + 3*SubFrameLenBits]));
                    if metric == MetricTreshold
                        BitShift = j_entry;
                        isOk = 1;
                        BitSeqNum = -1*(mod(j_stream, 2) - 2);
                        break
                    end
                end
            end
        end
    end

end

function [isOk, DWord] = CheckCRC(EWord)
% Функиця осуществляет проверку CRC для одного слова навигационного
% сообщения

% На входе:
%   EWord - слово (строка) с двумя битами предыдущего слова в начале, т.е.
%     всего 32 бита.

% На выходе: 
%   isOk - 1, если CRC сходится, 0 в противном случае.
%   DWord - декодированное слово (строка), т.е. всего 24 бита.

end