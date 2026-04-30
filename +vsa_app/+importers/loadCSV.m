function signal = loadCSV(filename, opts)
%LOADCSV Load I/Q from CSV file.
%
% Two columns expected: ordering controlled by opts.Layout ('IQ' or 'QI').
% Values are read as floating-point. If opts.Normalize is true and values
% appear to be integer (max abs > 1), they are scaled by opts.SampleType.
%
% opts: see loadIQ.

    signal = readDelimited(filename, opts, ',');
end

function signal = readDelimited(filename, opts, delimiter)
    raw = readmatrix(filename, ...
        'NumHeaderLines', opts.HeaderLines, ...
        'Delimiter', delimiter);

    if size(raw, 2) < 2
        error('loadCSV:tooFewColumns', ...
            'Expected at least 2 columns (I, Q); got %d.', size(raw, 2));
    end

    col1 = double(raw(:, 1));
    col2 = double(raw(:, 2));

    layout = lower(opts.Layout);
    switch layout
        case {'iq', 'interleavediq'}
            I = col1; Q = col2;
        case {'qi', 'interleavedqi'}
            I = col2; Q = col1;
        otherwise
            error('loadCSV:badLayout', 'Layout "%s" invalid for CSV/TXT.', opts.Layout);
    end

    [I, Q, scale] = maybeNormalize(I, Q, opts);

    iq = complex(I, Q);
    signal = vsa_app.util.IQSignal(iq, opts.Fs, ...
        'Fc', opts.Fc, ...
        'Source', char(filename), ...
        'Bits', NaN, ...
        'Meta', struct('format', 'csv', 'scale_factor', scale, ...
                       'header_lines', opts.HeaderLines, ...
                       'layout', opts.Layout));
end

function [I, Q, scale] = maybeNormalize(I, Q, opts)
    scale = 1;
    if ~opts.Normalize
        return;
    end
    maxAbs = max([abs(I); abs(Q)]);
    if maxAbs > 1.0001
        % Looks like integer counts — scale by SampleType full-scale.
        info = parseSampleType(opts.SampleType);
        if info.isFloat
            % Float that exceeds [-1,1]: warn but don't rescale.
            warning('loadCSV:floatOutOfRange', ...
                'Float values exceed [-1, 1]; max abs = %.3f.', maxAbs);
            return;
        end
        scale = 2^(info.bits - 1);
        I = I / scale;
        Q = Q / scale;
    end
end
