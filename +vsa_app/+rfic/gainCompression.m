function info = gainCompression(inputDBFS, outputDBFS)
%GAINCOMPRESSION Fit linear gain region and report 1 dB compression point.
%
% inputDBFS, outputDBFS : equal-length vectors of input/output power (dBFS).
%
% The linear region is taken as the lowest 1/3 of input powers. We fit a
% line in that region; 1 dB compression is the input where the measured
% output falls 1 dB below the extrapolated line.

    inputDBFS = inputDBFS(:);
    outputDBFS = outputDBFS(:);
    if numel(inputDBFS) ~= numel(outputDBFS)
        error('gainCompression:lengths', 'Input and output vectors must match.');
    end

    [inSorted, ord] = sort(inputDBFS);
    outSorted = outputDBFS(ord);

    nLin = max(2, floor(numel(inSorted) / 3));
    pLin = polyfit(inSorted(1:nLin), outSorted(1:nLin), 1);
    slope = pLin(1);
    intercept = pLin(2);
    expectedOut = slope * inSorted + intercept;
    delta = expectedOut - outSorted;   % positive = compressed

    idx = find(delta >= 1, 1, 'first');
    if isempty(idx)
        p1dB_in_dBFS = NaN;
        p1dB_out_dBFS = NaN;
    else
        p1dB_in_dBFS  = inSorted(idx);
        p1dB_out_dBFS = outSorted(idx);
    end

    info = struct( ...
        'slope',               slope, ...
        'intercept',           intercept, ...
        'p1dB_in_dBFS',        p1dB_in_dBFS, ...
        'p1dB_out_dBFS',       p1dB_out_dBFS, ...
        'compression_db',      delta);
end
