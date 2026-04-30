function signal = twoTone(fs, f1, f2, A1, A2, N)
%TWOTONE Synthetic two-tone complex signal.

    if nargin < 6, N = 8192; end
    n = (0:N-1).';
    iq = A1 * exp(1j*2*pi*f1/fs*n) + A2 * exp(1j*2*pi*f2/fs*n);
    signal = vsa_app.util.IQSignal(iq, fs, ...
        'Source', 'synthetic:twoTone', ...
        'Meta', struct('f1', f1, 'f2', f2, 'A1', A1, 'A2', A2));
end
