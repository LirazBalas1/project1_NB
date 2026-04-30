function [x, scaleFactor] = normalizeSamples(raw, typeInfo, normalize)
%NORMALIZESAMPLES Scale raw integer samples to [-1, 1] full-scale.
%
% raw       : numeric vector of raw decoded samples (already double after fread).
% typeInfo  : struct from parseSampleType.
% normalize : logical, false → returns raw double, scaleFactor = 1.
%
% Returns:
%   x           : double vector, normalized when requested.
%   scaleFactor : multiplier such that raw = x * scaleFactor.

    raw = double(raw);

    if ~normalize
        x = raw;
        scaleFactor = 1;
        return;
    end

    if typeInfo.isFloat
        if any(abs(raw) > 1.0001)
            warning('normalizeSamples:floatOutOfRange', ...
                'Float samples exceed [-1, 1]; max abs = %.3f.', max(abs(raw)));
        end
        x = raw;
        scaleFactor = 1;
        return;
    end

    bits = typeInfo.bits;
    if typeInfo.signed
        scaleFactor = 2^(bits - 1);
        x = raw / scaleFactor;
    else
        % Convert unsigned to signed-equivalent by removing midpoint, then scale.
        mid = 2^(bits - 1);
        x = (raw - mid) / mid;
        scaleFactor = mid;
    end
end
