function signal = qamSignal(fs, nSymbols, snr_db, M)
%QAMSIGNAL Synthetic square-QAM at 1 sample/symbol with AWGN.
%
% M : 16, 64, or 256

    rng(2);
    side = sqrt(M);
    if mod(side, 1) ~= 0
        error('qamSignal:badM', 'M must be a perfect square (16, 64, 256).');
    end
    levels = (-(side-1):2:(side-1));
    [I, Q] = meshgrid(levels, levels);
    pts = I(:) + 1j*Q(:);
    pts = pts / sqrt(mean(abs(pts).^2));   % unit avg power

    idx = randi(M, nSymbols, 1);
    symbols = pts(idx);

    if isfinite(snr_db)
        sigP = mean(abs(symbols).^2);
        noiseP = sigP / (10^(snr_db/10));
        noise = sqrt(noiseP/2) * (randn(nSymbols, 1) + 1j*randn(nSymbols, 1));
        symbols = symbols + noise;
    end

    signal = vsa_app.util.IQSignal(symbols, fs, ...
        'Source', sprintf('synthetic:%dqam', M), ...
        'Meta', struct('snr_db', snr_db, 'M', M, 'sps', 1));
end
