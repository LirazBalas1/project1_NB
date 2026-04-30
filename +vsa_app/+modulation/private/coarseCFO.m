function fOffsetHz = coarseCFO(symbols, fs, M)
%COARSECFO Coarse carrier frequency offset estimate via M-th-power method.
%
% For QPSK / square QAM: M=4 wipes the modulation, leaving a tone at
% M*fOffset. Find that peak via FFT and divide by M.
%
% symbols : received complex samples (already sampled at symbol rate or higher)
% fs      : sample rate of `symbols` (= symbol rate if 1 sps)
% M       : 2 (BPSK), 4 (QPSK/QAM), 8 (8PSK)

    z = symbols.^M;
    Z = fft(z);
    [~, idx] = max(abs(Z));
    Nz = numel(z);
    if idx <= Nz/2
        fpeak = (idx - 1) * fs / Nz;
    else
        fpeak = (idx - 1 - Nz) * fs / Nz;
    end
    fOffsetHz = fpeak / M;
end
