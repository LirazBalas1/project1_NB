function fOffsetHz = fineCFO(symbols, fs, M)
%FINECFO Sub-bin CFO estimate via M-th-power FFT + parabolic peak interpolation.
%
% fOffsetHz = fineCFO(symbols, fs, M)
%
% Like coarseCFO, but adds quadratic peak interpolation across (peak-1,
% peak, peak+1) bins of the M-th-power spectrum to recover sub-bin fractional
% frequency. Reduces estimator quantization from Fs/(N*M) Hz down to roughly
% (Fs/N/M) / 100 Hz at moderate SNR.
%
% Inputs:
%   symbols : received complex samples at the working sample rate
%   fs      : sample rate of `symbols`
%   M       : 2 (BPSK), 4 (QPSK / square QAM), 8 (8PSK)

    z  = symbols(:).^M;
    Nz = numel(z);
    Z  = fft(z);
    magZ = abs(Z);

    [~, idx] = max(magZ);

    % Wrap circular neighbours for parabolic interpolation.
    if idx == 1
        magNeighbours = [magZ(Nz); magZ(1); magZ(2)];
        kLocal = 2;
    elseif idx == Nz
        magNeighbours = [magZ(Nz-1); magZ(Nz); magZ(1)];
        kLocal = 2;
    else
        magNeighbours = magZ(idx-1 : idx+1);
        kLocal = 2;
    end

    delta = vsa_app.dsp.parabolicPeak(magNeighbours, kLocal);

    binSigned = (idx - 1) + delta;       % 0-based fractional bin
    if binSigned > Nz/2
        binSigned = binSigned - Nz;
    end

    fpeak = binSigned * fs / Nz;
    fOffsetHz = fpeak / M;
end
