function result = adaptiveSpectrum(signal, opts)
%ADAPTIVESPECTRUM Iteratively refine FFT peak frequency to maximum resolution.
%
% result = vsa_app.dsp.adaptiveSpectrum(signal, opts)
%
% Procedure:
%   1) First-pass spectrum at user NFFT (or signal length).
%   2) Find dominant peak; apply parabolic interpolation for sub-bin Hz.
%   3) Loop: chirp-Z transform on a narrow band [fpeak - half, fpeak + half]
%      with NFFT_zoom points → re-locate peak (parabolic) → halve `half`.
%      Exit when |Δfpeak| < FreqToleranceHz, max iterations reached, or
%      half collapses below tolerance.
%
% opts (struct, all optional):
%   NFFT             : default numel(signal.iq)
%   Window           : default 'hann'
%   FreqToleranceHz  : default signal.fs/NFFT * 1e-4
%   MaxZoomIters     : default 8
%   ZoomFactor       : default 32     (initial half-width = ZoomFactor bins)
%   NFFT_zoom        : default 16384  (samples in each CZT pass)
%   Tier             : '' (default) | 'Essentials' | 'Standard' | 'Advanced'
%                      If non-empty, calls vsa_app.util.Tier.check (warning
%                      only — never blocks).
%   Centered         : default true
%
% Returns spec-like struct with extra fields:
%   f, P, units, nfft, window, enbw_bins, enbw_hz, rbw_hz, fs, fc
%   peakFreqHz       : sub-bin refined peak frequency (Hz)
%   peakPowerEst     : log10-magnitude estimate at the refined peak (lin_PS scale)
%   zoom_iterations  : how many CZT zoom passes ran
%   converged        : true if the |Δfpeak| < FreqToleranceHz criterion fired
%   zoom_history     : (zoom_iterations)x2 matrix [fpeak, halfWidthHz] per pass

    if nargin < 2 || isempty(opts), opts = struct(); end
    fs = signal.fs;

    defaults = struct( ...
        'NFFT',            numel(signal.iq), ...
        'Window',          'hann', ...
        'FreqToleranceHz', [], ...
        'MaxZoomIters',    8, ...
        'ZoomFactor',      32, ...
        'NFFT_zoom',       16384, ...
        'Tier',            '', ...
        'Centered',        true);
    opts = mergeDefaults(opts, defaults);

    if isempty(opts.FreqToleranceHz)
        opts.FreqToleranceHz = fs / opts.NFFT * 1e-4;
    end

    % --- Pass 1: full-band spectrum --------------------------------------
    specOpts = struct( ...
        'NFFT',     opts.NFFT, ...
        'Window',   opts.Window, ...
        'Units',    'lin_PS', ...
        'Centered', opts.Centered);
    spec = vsa_app.dsp.spectrum(signal, specOpts);

    [~, k0] = max(spec.P);
    [delta, magRef] = vsa_app.dsp.parabolicPeak(sqrt(max(spec.P, 0)), k0);

    binHz = fs / opts.NFFT;
    if k0 == 1 || k0 == numel(spec.f)
        fpeak = spec.f(k0);
    else
        fpeak = spec.f(k0) + delta * binHz;
    end

    half = opts.ZoomFactor * binHz / 2;     % initial half-span [Hz]
    history = zeros(opts.MaxZoomIters, 2);
    converged = false;
    iter = 0;

    if ~isempty(opts.Tier)
        vsa_app.util.Tier.check(opts.Tier, signal, opts.NFFT_zoom);
    end

    iq = signal.iq(:);

    % --- Zoom passes: chirp-Z over a shrinking window --------------------
    for iter = 1:opts.MaxZoomIters
        fStart = fpeak - half;
        fSpan  = 2 * half;
        if fSpan <= 0
            break;
        end

        Xz = vsa_app.dsp.czt(iq, opts.NFFT_zoom, fs, fStart, fSpan);
        magZ = abs(Xz);

        [~, kz] = max(magZ);
        if kz > 1 && kz < opts.NFFT_zoom
            [dz, magRef] = vsa_app.dsp.parabolicPeak(magZ, kz);
        else
            dz = 0;
            magRef = log10(magZ(kz) + eps);
        end

        zoomBin = fSpan / opts.NFFT_zoom;
        fpeakNew = fStart + (kz - 1 + dz) * zoomBin;

        history(iter, :) = [fpeakNew, half];

        if abs(fpeakNew - fpeak) < opts.FreqToleranceHz
            fpeak = fpeakNew;
            converged = true;
            break;
        end

        fpeak = fpeakNew;
        half  = half / 2;
        if half < opts.FreqToleranceHz
            break;
        end
    end

    result = spec;
    result.peakFreqHz      = fpeak;
    result.peakPowerEst    = magRef;
    result.zoom_iterations = iter;
    result.converged       = converged;
    result.zoom_history    = history(1:iter, :);
end

function s = mergeDefaults(s, d)
    fns = fieldnames(d);
    for k = 1:numel(fns)
        f = fns{k};
        if ~isfield(s, f) || isempty(s.(f))
            s.(f) = d.(f);
        end
    end
end
