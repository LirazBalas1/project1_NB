function T = previewIQ(filename, opts, nSamples)
%PREVIEWIQ Return a debug table of the first nSamples I/Q values.
%
% T = vsa_app.importers.previewIQ(filename, opts, nSamples)
%
% Columns:
%   idx     : 1-based sample index
%   I_raw   : raw integer (or float) value as decoded
%   Q_raw   : raw integer (or float) value as decoded
%   I_hex   : hex string of raw I (only for integer types)
%   Q_hex   : hex string of raw Q (only for integer types)
%   I_norm  : normalized I in [-1, 1]
%   Q_norm  : normalized Q in [-1, 1]
%
% Use this BEFORE running any DSP — it is the fastest way to detect:
%   - I/Q swapped         : I/Q values look "wrong way around"
%   - Endian flipped      : raw values are wildly large/scrambled
%   - Wrong sample width  : raw values clip or are tiny
%   - Two's complement off: persistent DC offset in raw values

    if nargin < 3 || isempty(nSamples), nSamples = 16; end

    % Load both raw and normalized variants by toggling Normalize.
    optsRaw = opts;
    optsRaw.Normalize = false;
    rawSignal  = vsa_app.importers.loadIQ(filename, optsRaw);

    optsNorm = opts;
    optsNorm.Normalize = true;
    normSignal = vsa_app.importers.loadIQ(filename, optsNorm);

    n = min(nSamples, numel(rawSignal.iq));
    idx   = (1:n).';
    I_raw = real(rawSignal.iq(1:n));
    Q_raw = imag(rawSignal.iq(1:n));
    I_norm = real(normSignal.iq(1:n));
    Q_norm = imag(normSignal.iq(1:n));

    bits = rawSignal.bits;
    if isnan(bits) || ~isfinite(bits)
        I_hex = repmat({''}, n, 1);
        Q_hex = repmat({''}, n, 1);
    else
        I_hex = arrayfun(@(v) toHex(v, bits), I_raw, 'UniformOutput', false);
        Q_hex = arrayfun(@(v) toHex(v, bits), Q_raw, 'UniformOutput', false);
    end

    T = table(idx, I_raw, Q_raw, I_hex, Q_hex, I_norm, Q_norm);
end

function s = toHex(v, bits)
    if ~isfinite(v) || mod(v, 1) ~= 0
        s = '';
        return;
    end
    fullScale = 2^bits;
    if v < 0
        v = v + fullScale;
    end
    nibbles = ceil(bits / 4);
    s = upper(dec2hex(v, nibbles));
end
