function signal = loadMAT(filename, opts)
%LOADMAT Load I/Q from .mat file.
%
% Two modes:
%   1. opts.MatVarComplex non-empty: load that variable, expect complex vector.
%   2. Otherwise: load opts.MatVarI and opts.MatVarQ as separate real vectors,
%      combined per opts.Layout.
%
% opts: see loadIQ.

    if ~isempty(opts.MatVarComplex)
        S = load(filename, opts.MatVarComplex);
        if ~isfield(S, opts.MatVarComplex)
            error('loadMAT:varNotFound', 'Variable "%s" not in %s.', ...
                opts.MatVarComplex, filename);
        end
        z = S.(opts.MatVarComplex);
        if isreal(z)
            error('loadMAT:notComplex', ...
                'Variable "%s" is real; expected complex.', opts.MatVarComplex);
        end
        iq = z(:);
        meta = struct('format', 'mat', 'scale_factor', 1, ...
                      'var_complex', opts.MatVarComplex);
    else
        S = load(filename, opts.MatVarI, opts.MatVarQ);
        if ~isfield(S, opts.MatVarI) || ~isfield(S, opts.MatVarQ)
            error('loadMAT:varsNotFound', ...
                'Variables "%s" and/or "%s" not found in %s.', ...
                opts.MatVarI, opts.MatVarQ, filename);
        end
        col1 = double(S.(opts.MatVarI)(:));
        col2 = double(S.(opts.MatVarQ)(:));

        switch lower(opts.Layout)
            case {'iq', 'interleavediq'}
                I = col1; Q = col2;
            case {'qi', 'interleavedqi'}
                I = col2; Q = col1;
            otherwise
                error('loadMAT:badLayout', 'Layout "%s" invalid for MAT.', opts.Layout);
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
        meta = struct('format', 'mat', 'scale_factor', scale, ...
                      'var_i', opts.MatVarI, 'var_q', opts.MatVarQ, ...
                      'layout', opts.Layout);
    end

    signal = vsa_app.util.IQSignal(iq, opts.Fs, ...
        'Fc', opts.Fc, ...
        'Source', char(filename), ...
        'Bits', NaN, ...
        'Meta', meta);
end
