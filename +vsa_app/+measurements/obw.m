function info = obw(spec, pct)
%OBW Occupied bandwidth — narrowest contiguous band containing pct% of total power.
%
% info = vsa_app.measurements.obw(spec, pct)
%
% pct : default 99 (so OBW-99 in Keysight parlance).
%
% Returns:
%   info.bw_hz      : occupied bandwidth in Hz
%   info.f_low_hz   : lower edge
%   info.f_high_hz  : upper edge
%   info.fc_hz      : (f_low + f_high) / 2

    if nargin < 2 || isempty(pct), pct = 99; end
    if pct <= 0 || pct >= 100
        error('obw:badPct', 'pct must be in (0, 100), got %g.', pct);
    end

    [f, P_lin] = linearizeSpec(spec);
    [f, perm] = sort(f);
    P_lin = P_lin(perm);

    cumP = cumsum(P_lin);
    total = cumP(end);
    if total <= 0
        error('obw:noPower', 'Total spectrum power is non-positive.');
    end

    pLow  = (1 - pct/100) / 2;
    pHigh = 1 - pLow;
    f_low  = interp1(cumP/total, f, pLow,  'linear', 'extrap');
    f_high = interp1(cumP/total, f, pHigh, 'linear', 'extrap');

    info = struct( ...
        'bw_hz',     f_high - f_low, ...
        'f_low_hz',  f_low, ...
        'f_high_hz', f_high, ...
        'fc_hz',     (f_low + f_high) / 2);
end

function [f, P_lin] = linearizeSpec(spec)
    f = spec.f(:);
    units = lower(spec.units);
    switch units
        case {'dbfs', 'dbm'},                    P_lin = 10.^(spec.P/10);
        case {'lin_ps'},                          P_lin = spec.P;
        case {'dbfs/hz','dbm/hz'},                P_lin = 10.^(spec.P/10);
        case {'lin_psd'},                         P_lin = spec.P;
        otherwise, error('obw:units', 'Unsupported units "%s".', spec.units);
    end
end
