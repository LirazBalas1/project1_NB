function spec = spectrum(signal, opts)
%SPECTRUM Single-shot windowed FFT of an IQSignal.
%
% spec = vsa_app.dsp.spectrum(signal, opts)
%
% opts is a struct (all optional):
%   NFFT             : default = numel(signal.iq) (no zero-padding)
%   Window           : 'hann' (default) | 'rect' | 'hamming' | 'blackman'
%                      | 'flattop' | 'kaiser'
%   Beta             : kaiser beta (default 8.6)
%   Units            : 'dBFS' (default) | 'dBFS/Hz' | 'dBm' | 'dBm/Hz'
%                      | 'lin_PS' | 'lin_PSD'
%   RefImpedance     : Ω, default 50
%   RefFullScaleDBM  : dBm value of 0 dBFS (default NaN → derive from impedance)
%   Centered         : true (default) → fftshifted, f sweeps -fs/2..+fs/2.
%
% Returns spec struct:
%   f         : frequency vector [Hz]
%   P         : power vector in requested units
%   units     : char
%   nfft      : NFFT used
%   window    : window name
%   enbw_bins : ENBW in bins
%   enbw_hz   : ENBW in Hz
%   rbw_hz    : enbw_hz (alias)
%   fs        : passthrough
%   fc        : passthrough

    if nargin < 2 || isempty(opts), opts = struct(); end
    opts = applyDefaults(opts, signal);

    iq = signal.iq(:);
    N0 = numel(iq);
    NFFT = opts.NFFT;

    if NFFT < N0
        % truncate
        iq = iq(1:NFFT);
    elseif NFFT > N0
        iq(end+1:NFFT) = 0;  % zero-pad
    end

    win = vsa_app.dsp.window(opts.Window, NFFT, 'Beta', opts.Beta);
    xw  = applyWindow(iq, win.w);
    X   = fft(xw, NFFT);

    P = psdScaling(X, win, signal.fs, opts.Units, opts.RefImpedance, opts.RefFullScaleDBM);

    % Frequency axis (two-sided complex, centered around 0).
    f = (0:NFFT-1).' * (signal.fs / NFFT);
    if opts.Centered
        f = f - signal.fs * (f >= signal.fs / 2);   % wrap to (-fs/2, fs/2]
        [f, perm] = sort(f);
        P = P(perm);
    end

    enbw_hz = win.enbw * signal.fs / NFFT;

    spec = struct( ...
        'f',          f, ...
        'P',          P, ...
        'units',      opts.Units, ...
        'nfft',       NFFT, ...
        'window',     win.name, ...
        'enbw_bins',  win.enbw, ...
        'enbw_hz',    enbw_hz, ...
        'rbw_hz',     enbw_hz, ...
        'fs',         signal.fs, ...
        'fc',         signal.fc);
end

function opts = applyDefaults(opts, signal)
    defaults = struct( ...
        'NFFT',            numel(signal.iq), ...
        'Window',          'hann', ...
        'Beta',            8.6, ...
        'Units',           'dBFS', ...
        'RefImpedance',    50, ...
        'RefFullScaleDBM', NaN, ...
        'Centered',        true);
    fns = fieldnames(defaults);
    for k = 1:numel(fns)
        f = fns{k};
        if ~isfield(opts, f) || (ischar(defaults.(f)) && isempty(opts.(f)))
            opts.(f) = defaults.(f);
        end
    end
end
