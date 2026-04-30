function signal = loadHEX(filename, opts)
%LOADHEX Load I/Q from packed hex text file.
%
% File contains hex characters (whitespace and commas ignored). Each sample
% is opts.HexWidth bits wide. Samples are interpreted as signed two's
% complement (default) and grouped per opts.Layout (interleaved IQ/QI).
%
% opts: see loadIQ.

    if opts.HeaderLines > 0
        fid = fopen(filename, 'r');
        if fid < 0, error('loadHEX:openFailed', 'Could not open %s.', filename); end
        cleanup = onCleanup(@() fclose(fid));
        for k = 1:opts.HeaderLines
            fgetl(fid);
        end
        body = fread(fid, Inf, '*char')';
    else
        body = fileread(filename);
    end

    body = regexprep(body, '0x', '');
    body = regexprep(body, '[\s,;_]+', '');
    body = regexprep(body, '[^0-9a-fA-F]', '');

    bits = opts.HexWidth;
    if mod(bits, 4) ~= 0
        error('loadHEX:badWidth', 'HexWidth %d must be a multiple of 4.', bits);
    end
    nibbles = bits / 4;

    if mod(numel(body), nibbles) ~= 0
        truncate = numel(body) - mod(numel(body), nibbles);
        warning('loadHEX:trailingNibbles', ...
            'Trailing nibbles dropped (%d -> %d chars).', numel(body), truncate);
        body = body(1:truncate);
    end

    nSamples = numel(body) / nibbles;
    raw = zeros(nSamples, 1);
    fullScale = 2^bits;
    halfScale = 2^(bits - 1);

    for k = 1:nSamples
        token = body((k-1)*nibbles + 1 : k*nibbles);
        v = hex2dec(token);
        if v >= halfScale
            v = v - fullScale;  % two's complement
        end
        raw(k) = v;
    end

    if mod(numel(raw), 2) ~= 0
        warning('loadHEX:oddSamples', ...
            'Odd number of samples (%d); dropping last.', numel(raw));
        raw = raw(1:end-1);
    end

    switch lower(opts.Layout)
        case {'interleavediq', 'iq'}
            I = raw(1:2:end);
            Q = raw(2:2:end);
        case {'interleavedqi', 'qi'}
            Q = raw(1:2:end);
            I = raw(2:2:end);
        otherwise
            error('loadHEX:badLayout', 'Layout "%s" invalid for HEX.', opts.Layout);
    end

    scale = 1;
    if opts.Normalize
        scale = halfScale;
        I = I / scale;
        Q = Q / scale;
    end

    iq = complex(I, Q);
    signal = vsa_app.util.IQSignal(iq, opts.Fs, ...
        'Fc', opts.Fc, ...
        'Source', char(filename), ...
        'Bits', bits, ...
        'Meta', struct('format', 'hex', 'scale_factor', scale, ...
                       'hex_width', bits, ...
                       'layout', opts.Layout));
end
