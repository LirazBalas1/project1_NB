function signal = loadBIN(filename, opts)
%LOADBIN Load I/Q from raw binary file.
%
% Supports interleaved IQ/QI for ints (signed/unsigned, 8/12/14/16/24/32)
% and floats (single/double). Endianness via opts.Endian, header skip via
% opts.HeaderBytes.
%
% opts: see loadIQ.

    info = parseSampleType(opts.SampleType);

    switch lower(opts.Endian)
        case 'little'
            machineFmt = 'ieee-le';
        case 'big'
            machineFmt = 'ieee-be';
        otherwise
            error('loadBIN:badEndian', 'Endian "%s" invalid (use little/big).', opts.Endian);
    end

    fid = fopen(filename, 'r', machineFmt);
    if fid < 0
        error('loadBIN:openFailed', 'Could not open %s.', filename);
    end
    cleanup = onCleanup(@() fclose(fid));

    if opts.HeaderBytes > 0
        fseek(fid, opts.HeaderBytes, 'bof');
    end

    raw = fread(fid, Inf, ['*' info.matlabClass]);
    raw = double(raw);

    if mod(numel(raw), 2) ~= 0
        warning('loadBIN:oddSamples', ...
            'File contains an odd number of samples (%d); dropping last.', numel(raw));
        raw = raw(1:end-1);
    end

    layout = lower(opts.Layout);
    switch layout
        case {'interleavediq', 'iq'}
            I = raw(1:2:end);
            Q = raw(2:2:end);
        case {'interleavedqi', 'qi'}
            Q = raw(1:2:end);
            I = raw(2:2:end);
        otherwise
            error('loadBIN:badLayout', 'Layout "%s" invalid for BIN.', opts.Layout);
    end

    [I, scale] = normalizeSamples(I, info, opts.Normalize);
    [Q, ~]     = normalizeSamples(Q, info, opts.Normalize);

    iq = complex(I, Q);
    signal = vsa_app.util.IQSignal(iq, opts.Fs, ...
        'Fc', opts.Fc, ...
        'Source', char(filename), ...
        'Bits', info.bits, ...
        'Meta', struct('format', 'bin', 'scale_factor', scale, ...
                       'sample_type', opts.SampleType, ...
                       'endian', opts.Endian, ...
                       'header_bytes', opts.HeaderBytes, ...
                       'layout', opts.Layout));
end
