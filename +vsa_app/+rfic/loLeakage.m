function info = loLeakage(signal, opts)
%LOLEAKAGE Local-oscillator leakage measured as DC-bin power vs strongest tone.
%
% AD9361-relevant when capturing at baseband: the LO leakage shows up as a
% spike at DC. We compare DC-bin power to the strongest non-DC peak.
%
% opts (optional):
%   NFFT   : default 16384 or signal length, whichever smaller
%   Window : default 'flattop' (lobe-amplitude-accurate for tones)
%   ExclusionHz : DC exclusion zone for "strongest tone" search (default rbw*5)
%
% Returns:
%   dc_dBFS         : DC bin power (dBFS, flat-top corrected)
%   tone_dBFS       : strongest non-DC peak power
%   tone_freq_hz    : its frequency
%   leakage_dBc     : dc_dBFS - tone_dBFS (negative if leakage is below carrier)

    if nargin < 2 || isempty(opts), opts = struct(); end
    if ~isfield(opts, 'NFFT'),   opts.NFFT = min(16384, numel(signal.iq)); end
    if ~isfield(opts, 'Window'), opts.Window = 'flattop'; end

    spec = vsa_app.dsp.spectrum(signal, ...
        struct('NFFT', opts.NFFT, 'Window', opts.Window, 'Units', 'dBFS', ...
               'Centered', true));

    if ~isfield(opts, 'ExclusionHz') || isempty(opts.ExclusionHz)
        opts.ExclusionHz = spec.rbw_hz * 5;
    end

    f = spec.f(:);
    P = spec.P(:);

    [~, dcIdx] = min(abs(f));
    dcDB = P(dcIdx);

    mask = abs(f) > opts.ExclusionHz;
    candidate = P;
    candidate(~mask) = -Inf;
    [toneDB, toneIdx] = max(candidate);

    info = struct( ...
        'dc_dBFS',      dcDB, ...
        'tone_dBFS',    toneDB, ...
        'tone_freq_hz', f(toneIdx), ...
        'leakage_dBc',  dcDB - toneDB);
end
