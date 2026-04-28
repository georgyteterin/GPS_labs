InitVec = [1 1 1 1 1 1 1 1 1 1];

WorkVec = InitVec;
for j_step = 1:length(InitVec)
    % [WorkVec, b] = shift(WorkVec);
    WorkVec = Shift(WorkVec);
    % fprintf("%d", b); fprintf(" "); fprintf("%d", WorkVec); fprintf("\n");
end

function [ShiftedVec, OutputBit] = Shift(InputVec)
    % G1         = logical([0 0 1 0 0 0 0 0 0 1]);
    G1         = logical([0 1 1 0 0 1 0 1 1 1]);
    ShiftedVec = InputVec;
    XorBit     = mod(sum(InputVec(G1)), 2);
    ShiftedVec = [XorBit ShiftedVec(1 : end - 1)];
    OutputBit  = InputVec(end);
end

