function Res = P30_NonCohDemodSatsSigs(inRes, Params)
%
% Функция некогерентной демодуляции сигналов спутников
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
    Demod = struct( ...
        'Bits', {cell(Res.Search.NumSats, 1)} ...
    );
    % Каждый элемент cell-массива Bits - массив 4хN значений 0/1, где
    %   N - количество демодулированных бит.

%% УСТАНОВКА ПАРАМЕТРОВ
    
%% РАСЧЁТ ПАРАМЕТРОВ
    % Количество периодов CA-кода, приходящихся на один бит
        CAPerBit = 20;

%% ОСНОВНАЯ ЧАСТЬ ФУНКЦИИ - ЦИКЛ ПО НАЙДЕННЫМ СПУТНИКАМ
    for j_sat = 1:Res.Search.NumSats
    
        PCorVals = Res.Track.CorVals{j_sat};
        startPos = Res.BitSync.CAShifts(j_sat);
        desiredLen = length(PCorVals(startPos : end));
        NumBits = floor(desiredLen / CAPerBit);
        possibleLen = NumBits * CAPerBit;
        PCorValsSync = PCorVals((1 : possibleLen) + startPos);
        PCorValsSyncMtrx = reshape(PCorValsSync, CAPerBit, NumBits).';
    
        dP = zeros(NumBits, 1);
        for j_bit = 1 : NumBits - 1
            for j_CA = 1 : CAPerBit - 1
                dP(j_bit) = dP(j_bit) + ...
                    PCorValsSync(j_CA + j_bit*CAPerBit)*...
                    conj(PCorValsSync(j_CA + (j_bit - 1)*CAPerBit));
            end
        end
        
        ddP = zeros(NumBits-1, 1);
        for j_bit = 1 : NumBits-1
            ddP(j_bit) = dP(j_bit + 1)*conj(dP(j_bit));
        end
    
        ddB = real(ddP) < 0;
        dB(1, :) = mod(cumsum([0; ddB]), 2);
        dB(2, :) = mod(cumsum([1; ddB]), 2);
        B(1, :) = mod(cumsum([0 dB(1, :)]), 2);
        B(2, :) = mod(cumsum([1 dB(2, :)]), 2);
    
        Demod.Bits{j_sat} = B;
    end
    % Сохранение поля 
    Res.Demod = Demod;