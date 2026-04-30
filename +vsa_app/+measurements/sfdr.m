function info = sfdr(spec, opts)
%SFDR Spurious-free dynamic range (signal peak vs largest spur).
%
% info = vsa_app.measurements.sfdr(spec, opts)
%
% opts (optional):
%   ExclusionHz : exclusion zone around the main peak (default rbw_hz * 5)
%   IgnoreDC    : exclude |f| < ExclusionHz around DC too (default true)
%
% Returns:
%   info.signal_freq_hz, info.signal_dB
%   info.spur_freq_hz,   info.spur_dB
%   info.sfdr_db = signal_dB - spur_dB

    if nargin < 2 || isempty(opts), opts = struct(); end
    if ~isfield(opts, 'ExclusionHz') || isempty(opts.ExclusionHz)
        opts.ExclusionHz = spec.rbw_hz * 5;
    end
    if ~isfield(opts, 'IgnoreDC'), opts.IgnoreDC = true; end

    f = spec.f(:);
    P = spec.P(:);

    [sigP, sigIdx] = max(P);
    sigF = f(sigIdx);

    mask = abs(f - sigF) > opts.ExclusionHz;
    if opts.IgnoreDC
        mask = mask & abs(f) > opts.ExclusionHz;
    end
    candidate = P;
    candidate(~mask) = -Inf;

    [spurP, spurIdx] = max(candidate);
    if ~isfinite(spurP)
        spurF = NaN;
        sfdr_db = Inf;
    else
        spurF = f(spurIdx);
        sfdr_db = sigP - spurP;
    end

    info = struct( ...
        'signal_freq_hz', sigF, 'signal_dB', sigP, ...
        'spur_freq_hz',   spurF, 'spur_dB',  spurP, ...
        'sfdr_db',        sfdr_db);
end
