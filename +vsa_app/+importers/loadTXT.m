function signal = loadTXT(filename, opts)
%LOADTXT Load I/Q from whitespace/tab-delimited text file.
%
% Two columns expected: ordering controlled by opts.Layout ('IQ' or 'QI').
%
% opts: see loadIQ.

    raw = readmatrix(filename, ...
        'NumHeaderLines', opts.HeaderLines, ...
        'FileType', 'text');

    if size(raw, 2) < 2
        error('loadTXT:tooFewColumns', ...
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
            error('loadTXT:badLayout', 'Layout "%s" invalid for TXT.', opts.Layout);
    end

    scale = 1;
    if opts.Normalize
        maxAbs = max([abs(I); abs(Q)]);
        if maxAbs > 1.0001
            info = parseSampleType(opts.SampleType);
            if ~info.isFloat
                scale = 2^(info.bits - 1);
                I = I / scale;
                Q = Q / scale;
            end
        end
    end

    iq = complex(I, Q);
    signal = vsa_app.util.IQSignal(iq, opts.Fs, ...
        'Fc', opts.Fc, ...
        'Source', char(filename), ...
        'Bits', NaN, ...
        'Meta', struct('format', 'txt', 'scale_factor', scale, ...
                       'header_lines', opts.HeaderLines, ...
                       'layout', opts.Layout));
end
