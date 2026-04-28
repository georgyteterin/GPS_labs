clear, clc

load("D:\uni\course_5\sem_2\SNS\MATLAB\P-Model\Results_Rate2_NonCoh\Rate2.mat")

NumSats = Res.Search.NumSats;
Words = Res.SubFrames.Words;
% Constants
NumWordsPerSubFrame = 10;
HowIdx = 2;
% Calc
NumSubFrames = size(Words{1}, 1);
HowMessages = cell(NumSats, NumSubFrames);

for j_sat = 1 : NumSats

    WordsCurSat = Words{j_sat};
    
    for j_subframe = 1 : NumSubFrames
    
        WordsCurSubFrame = WordsCurSat(j_subframe, :);
        for j_word = 1 : NumWordsPerSubFrame
            
            ScndWord = cell2mat(WordsCurSubFrame(1, HowIdx));
            HowMes = ParseHow(ScndWord);
            HowMessages{j_sat, j_subframe} = HowMes;
            if HowMes.SubFrameId == 2
                ScndSubFrameData = ParseScndSubFrame(WordsCurSubFrame);
            end
        
        end
    
    end
end



function HowMes = ParseHow(word)
    
    TowInds = 1 : 17;
    AlertFlagIdx = 18;
    AntiSpoofFlagIdx = 19;
    SubFrameIdInds = 20 : 22;
    
    HowMes = struct(...
        "TimeOfWeek", [], ...
        "AlertFlag", [], ...
        "AntiSpoofFlag", [], ...
        "SubFrameId", []);

    HowMes.TimeOfWeek    = u_convert(word(TowInds));
    HowMes.AlertFlag     = u_convert(word(AlertFlagIdx));
    HowMes.AntiSpoofFlag = u_convert(word(AntiSpoofFlagIdx));
    HowMes.SubFrameId    = u_convert(word(SubFrameIdInds));
    
end

function ScndSubFrameData = ParseScndSubFrame(SubFrame)

    FirstWord   = SubFrame{1};
    ScndWord    = SubFrame{2};
    ThirdWord   = SubFrame{3};
    ForthWord   = SubFrame{4};
    FifthWord   = SubFrame{5};
    SixthWord   = SubFrame{6};
    SeventhWord = SubFrame{7};
    EighthWord  = SubFrame{8};
    NinthWord   = SubFrame{9};
    TenthWord   = SubFrame{10};

    Octet = (1 : 8);
    TwoOctet = (1 : 16);
    ThreeOctet = (1 : 24);

    ScndSubFrameData = struct(...
        "IODE", [], ...
        "C_rs", [], ...
        "dN", [], ...
        "M0", [], ...
        "C_uc", [], ...
        "e", [], ...
        "C_us", [], ...
        "A_sqrt", [], ...
        "t_oe", [], ...
        "FitIntervalFlag", [], ...
        "AODO", []);

    ScndSubFrameData.IODE = s_convert(ThirdWord(Octet));
    ScndSubFrameData.A_sqrt = (2^-19)*u_convert([EighthWord(Octet + 16), NinthWord(ThreeOctet)]);


end

function ints = u_convert(bits)
    % Unsigned bit2int
    ints = bit2int(bits.', length(bits), true, "IsSigned",false);
end

function ints = s_convert(bits)
    % Unsigned bit2int
    ints = bit2int(bits.', length(bits), true, "IsSigned",true);
end