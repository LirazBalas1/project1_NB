function signal = qpskSignal(fs, nSymbols, snr_db, cfo_hz)
%QPSKSIGNAL Synthetic QPSK at 1 sample/symbol with optional AWGN and CFO.

    if nargin < 4 || isempty(cfo_hz), cfo_hz = 0; end
    rng(1);
    bits = randi([0 3], nSymbols, 1);
    constellation = [1+1j; -1+1j; -1-1j; 1-1j] / sqrt(2);
    symbols = constellation(bits + 1);

    n = (0:nSymbols-1).';
    if cfo_hz ~= 0
        symbols = symbols .* exp(1j * 2*pi * cfo_hz / fs * n);
    end

    if isfinite(snr_db)
        sigP = mean(abs(symbols).^2);
        noiseP = sigP / (10^(snr_db/10));
        noise = sqrt(noiseP/2) * (randn(nSymbols, 1) + 1j*randn(nSymbols, 1));
        symbols = symbols + noise;
    end

    signal = vsa_app.util.IQSignal(symbols, fs, ...
        'Source', 'synthetic:qpsk', ...
        'Meta', struct('snr_db', snr_db, 'cfo_hz', cfo_hz, 'sps', 1));
end
