function spec = computePSD(signal, opts)
%COMPUTEPSD Welch's PSD of an IQSignal with overlap and averaging.
%
% spec = vsa_app.dsp.computePSD(signal, opts)
%
% opts (all optional):
%   SegmentLength : default 4096 (or signal length if shorter)
%   Overlap       : 0..0.95 fraction (default 0.5)
%   Window        : 'hann' (default), or any vsa_app.dsp.window name
%   Beta          : kaiser beta (default 8.6)
%   Averages      : 'auto' (default — use as many segments as fit) | integer K
%   Detrend       : true (default) — subtract per-segment mean
%   Units         : 'dBFS/Hz' (default) | 'dBFS' | 'dBm' | 'dBm/Hz' | 'lin_*'
%   RefImpedance / RefFullScaleDBM / Centered : as in spectrum.m
%
% Returns spec struct (same shape as spectrum.m), plus:
%   averages  : number of segments averaged
%   segLength : segment length used

    if nargin < 2 || isempty(opts), opts = struct(); end
    opts = applyDefaults(opts, signal);

    iq = signal.iq(:);
    N  = numel(iq);
    L  = min(opts.SegmentLength, N);
    if opts.Overlap < 0 || opts.Overlap >= 1
        error('computePSD:badOverlap', 'Overlap must be in [0, 1).');
    end
    step = max(1, round(L * (1 - opts.Overlap)));

    nSegMax = floor((N - L) / step) + 1;
    if ischar(opts.Averages) || isstring(opts.Averages)
        if strcmpi(opts.Averages, 'auto')
            K = nSegMax;
        else
            error('computePSD:badAverages', 'Averages must be ''auto'' or integer.');
        end
    else
        K = min(opts.Averages, nSegMax);
    end
    if K < 1
        error('computePSD:tooShort', ...
            'Signal length %d shorter than segment length %d.', N, L);
    end

    win = vsa_app.dsp.window(opts.Window, L, 'Beta', opts.Beta);

    accum = zeros(L, 1);
    for k = 1:K
        idx = (k-1)*step + (1:L);
        seg = iq(idx);
        if opts.Detrend
            seg = seg - mean(seg);
        end
        Xw = fft(applyWindow(seg, win.w), L);
        accum = accum + abs(Xw).^2;
    end

    % Use psdScaling on a synthetic "averaged" complex spectrum: take sqrt
    % of the mean magnitude squared so the |X|^2 inside psdScaling matches.
    avgMag2 = accum / K;
    Xrep    = sqrt(avgMag2);  % phase irrelevant for power
    P = psdScaling(Xrep, win, signal.fs, opts.Units, ...
                   opts.RefImpedance, opts.RefFullScaleDBM);

    f = (0:L-1).' * (signal.fs / L);
    if opts.Centered
        f = f - signal.fs * (f >= signal.fs / 2);
        [f, perm] = sort(f);
        P = P(perm);
    end

    enbw_hz = win.enbw * signal.fs / L;

    spec = struct( ...
        'f',          f, ...
        'P',          P, ...
        'units',      opts.Units, ...
        'nfft',       L, ...
        'window',     win.name, ...
        'enbw_bins',  win.enbw, ...
        'enbw_hz',    enbw_hz, ...
        'rbw_hz',     enbw_hz, ...
        'fs',         signal.fs, ...
        'fc',         signal.fc, ...
        'averages',   K, ...
        'segLength',  L);
end

function opts = applyDefaults(opts, signal)
    Ldef = min(4096, numel(signal.iq));
    defaults = struct( ...
        'SegmentLength',   Ldef, ...
        'Overlap',         0.5, ...
        'Window',          'hann', ...
        'Beta',            8.6, ...
        'Averages',        'auto', ...
        'Detrend',         true, ...
        'Units',           'dBFS/Hz', ...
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
