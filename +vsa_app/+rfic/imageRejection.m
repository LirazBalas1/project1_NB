function info = imageRejection(signal, fToneHz, opts)
%IMAGEREJECTION Ratio of tone power at +fTone vs the image at -fTone, in dB.
%
% Used with a single-tone fixture (one positive-frequency tone). Gain/phase
% imbalance leaks energy into the image bin at -fTone. IRR is the dB ratio.
%
% opts (optional):
%   NFFT   : default min(16384, length)
%   Window : default 'flattop'
%
% Returns:
%   tone_dBFS   : peak at +fTone
%   image_dBFS  : peak at -fTone
%   irr_db      : tone_dBFS - image_dBFS

    if nargin < 3 || isempty(opts), opts = struct(); end
    if ~isfield(opts, 'NFFT'),   opts.NFFT = min(16384, numel(signal.iq)); end
    if ~isfield(opts, 'Window'), opts.Window = 'flattop'; end

    spec = vsa_app.dsp.spectrum(signal, ...
        struct('NFFT', opts.NFFT, 'Window', opts.Window, 'Units', 'dBFS'));

    [tone_dB,  ~] = bandPeak(spec, +fToneHz, spec.rbw_hz * 3);
    [image_dB, ~] = bandPeak(spec, -fToneHz, spec.rbw_hz * 3);

    info = struct( ...
        'tone_dBFS',   tone_dB, ...
        'image_dBFS',  image_dB, ...
        'irr_db',      tone_dB - image_dB);
end

function [pkDB, pkF] = bandPeak(spec, fTarget, halfBW)
    f = spec.f(:);
    P = spec.P(:);
    mask = abs(f - fTarget) <= halfBW;
    if ~any(mask)
        pkDB = -Inf; pkF = NaN; return;
    end
    sub = P(mask);
    fsub = f(mask);
    [pkDB, idx] = max(sub);
    pkF = fsub(idx);
end
