function [decisions, distances] = symbolDecide(symbols, reference)
%SYMBOLDECIDE Slice received symbols to nearest reference points.
%
% symbols   : Nx1 complex received samples
% reference : Mx1 complex reference constellation
%
% Returns:
%   decisions : Nx1 complex (snapped to closest reference)
%   distances : Nx1 abs distance to chosen reference

    symbols = symbols(:);
    reference = reference(:).';   % row
    diffs = symbols - reference;  % broadcasting [N x M]
    [distances, idx] = min(abs(diffs), [], 2);
    decisions = reference(idx).';
    decisions = decisions(:);
end
