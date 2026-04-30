function out = spectrogram(signal, opts)
%SPECTROGRAM Short-time Fourier transform of an IQSignal.
%
% out = vsa_app.dsp.spectrogram(signal, opts)
%
% opts (all optional, defaults match computePSD):
%   SegmentLength : 1024
%   Overlap       : 0.75
%   Window        : 'hann'
%   Beta          : kaiser beta
%   Units         : 'dBFS' (default) | 'dBFS/Hz' | 'dBm' | 'dBm/Hz' | 'lin_PS' | 'lin_PSD'
%   RefImpedance / RefFullScaleDBM
%   Centered      : true
%
% Returns:
%   out.S        : matrix [NFFT × nFrames]
%   out.f        : frequency vector [Hz]
%   out.t        : time vector [s] (frame center times)
%   out.units    : char
%   out.nfft     : NFFT
%   out.window   : window name
%   out.enbw_hz  : Hz
%   out.fs / fc  : passthrough

    if nargin < 2 || isempty(opts), opts = struct(); end
    opts = applyDefaults(opts, signal);

    iq = signal.iq(:);
    N  = numel(iq);
    L  = min(opts.SegmentLength, N);
    step = max(1, round(L * (1 - opts.Overlap)));
    nFrames = floor((N - L) / step) + 1;
    if nFrames < 1
        error('spectrogram:tooShort', ...
            'Signal length %d shorter than segment length %d.', N, L);
    end

    win = vsa_app.dsp.window(opts.Window, L, 'Beta', opts.Beta);

    S = zeros(L, nFrames);
    for k = 1:nFrames
        idx = (k-1)*step + (1:L);
        seg = iq(idx);
        Xw  = fft(applyWindow(seg, win.w), L);
        S(:, k) = psdScaling(Xw, win, signal.fs, opts.Units, ...
                             opts.RefImpedance, opts.RefFullScaleDBM);
    end

    f = (0:L-1).' * (signal.fs / L);
    if opts.Centered
        f = f - signal.fs * (f >= signal.fs / 2);
        [f, perm] = sort(f);
        S = S(perm, :);
    end
    t = ((0:nFrames-1).' * step + L/2) / signal.fs;

    enbw_hz = win.enbw * signal.fs / L;

    out = struct( ...
        'S',         S, ...
        'f',         f, ...
        't',         t, ...
        'units',     opts.Units, ...
        'nfft',      L, ...
        'window',    win.name, ...
        'enbw_hz',   enbw_hz, ...
        'fs',        signal.fs, ...
        'fc',        signal.fc);
end

function opts = applyDefaults(opts, signal) %#ok<INUSD>
    defaults = struct( ...
        'SegmentLength',   1024, ...
        'Overlap',         0.75, ...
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
