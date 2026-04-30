classdef IQStreamReader < handle
%IQSTREAMREADER Chunked binary I/Q file reader.
%
% Created by vsa_app.importers.loadIQStream(filename, opts).
% Reads BIN/DAT only (interleaved IQ/QI int/float).

    properties (Access = private)
        Fid           = -1
        Filename      = ''
        Opts          = struct()
        Info          = struct()
        HeaderOffset  = 0
        ClosedFlag    = false
    end

    methods
        function obj = IQStreamReader(filename, opts)
            opts = applyDefaults(opts);
            if ~isfield(opts, 'Fs') || isempty(opts.Fs)
                error('IQStreamReader:missingFs', 'opts.Fs required.');
            end
            obj.Filename = char(filename);
            obj.Opts = opts;
            obj.Info = parseSampleType(opts.SampleType);

            switch lower(opts.Endian)
                case 'little', mf = 'ieee-le';
                case 'big',    mf = 'ieee-be';
                otherwise, error('IQStreamReader:badEndian', 'Endian "%s" invalid.', opts.Endian);
            end

            obj.Fid = fopen(obj.Filename, 'r', mf);
            if obj.Fid < 0
                error('IQStreamReader:openFailed', 'Could not open %s.', filename);
            end
            if opts.HeaderBytes > 0
                fseek(obj.Fid, opts.HeaderBytes, 'bof');
            end
            obj.HeaderOffset = ftell(obj.Fid);
        end

        function chunk = read(obj, N)
            if obj.ClosedFlag
                error('IQStreamReader:closed', 'Reader is closed.');
            end
            nRaw = 2 * N;
            raw = fread(obj.Fid, nRaw, ['*' obj.Info.matlabClass]);
            raw = double(raw);
            if mod(numel(raw), 2) ~= 0
                raw = raw(1:end-1);
            end
            if isempty(raw)
                chunk = vsa_app.util.IQSignal(complex(zeros(0,1), zeros(0,1)), ...
                    obj.Opts.Fs, 'Fc', obj.Opts.Fc, ...
                    'Source', 'stream:eof', 'Bits', obj.Info.bits);
                return;
            end

            switch lower(obj.Opts.Layout)
                case {'interleavediq','iq'}
                    I = raw(1:2:end); Q = raw(2:2:end);
                case {'interleavedqi','qi'}
                    Q = raw(1:2:end); I = raw(2:2:end);
                otherwise
                    error('IQStreamReader:badLayout', 'Layout "%s".', obj.Opts.Layout);
            end

            [I, scale] = normalizeSamples(I, obj.Info, obj.Opts.Normalize);
            [Q, ~]     = normalizeSamples(Q, obj.Info, obj.Opts.Normalize);
            iq = complex(I, Q);

            chunk = vsa_app.util.IQSignal(iq, obj.Opts.Fs, ...
                'Fc',     obj.Opts.Fc, ...
                'Source', 'stream', ...
                'Bits',   obj.Info.bits, ...
                'Meta',   struct('format', 'bin', 'scale_factor', scale, ...
                                 'sample_type', obj.Opts.SampleType, ...
                                 'endian', obj.Opts.Endian, ...
                                 'layout', obj.Opts.Layout));
        end

        function reset(obj)
            if obj.ClosedFlag, error('IQStreamReader:closed', 'Reader closed.'); end
            fseek(obj.Fid, obj.HeaderOffset, 'bof');
        end

        function n = totalSamples(obj)
            s = dir(obj.Filename);
            if isempty(s), n = NaN; return; end
            bytesAvail = s.bytes - obj.HeaderOffset;
            bytesPerSample = ceil(obj.Info.bits/8) * 2;
            n = floor(bytesAvail / bytesPerSample);
        end

        function close(obj)
            if ~obj.ClosedFlag && obj.Fid > 0
                fclose(obj.Fid);
                obj.ClosedFlag = true;
            end
        end

        function delete(obj)
            obj.close();
        end
    end
end

function opts = applyDefaults(opts)
    defaults = struct( ...
        'Layout',      'interleavedIQ', ...
        'SampleType',  'int16', ...
        'Endian',      'little', ...
        'HeaderBytes', 0, ...
        'Fs',          [], ...
        'Fc',          NaN, ...
        'Normalize',   true);
    fns = fieldnames(defaults);
    for k = 1:numel(fns)
        f = fns{k};
        if ~isfield(opts, f) || (ischar(defaults.(f)) && isempty(opts.(f)))
            opts.(f) = defaults.(f);
        end
    end
end
