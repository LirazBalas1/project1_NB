function info = thd(spec, fundamentalHz, harmonics)
%THD Total harmonic distortion at the given fundamental, summing N harmonics.
%
% info = vsa_app.measurements.thd(spec, fundamentalHz, harmonics)
%
% harmonics : default 5 → measures 2*f0, 3*f0, ..., 6*f0.
%
% Returns:
%   info.fundamental_db
%   info.harmonics : table (n, freq_hz, power_db, power_lin)
%   info.thd_db    = 10*log10(sum harmonic_lin / fundamental_lin)
%   info.thd_pct   = 100 * sqrt(sum harmonic_lin / fundamental_lin)

    if nargin < 3 || isempty(harmonics), harmonics = 5; end

    f = spec.f(:);
    P = spec.P(:);

    fundLin = peakPower(f, P, fundamentalHz, spec.rbw_hz);

    rows = struct('n', {}, 'freq_hz', {}, 'power_db', {}, 'power_lin', {});
    sumLin = 0;
    for n = 2:(harmonics + 1)
        target = n * fundamentalHz;
        if abs(target) > max(abs(f))
            break;
        end
        [linP, dbP] = peakPower(f, P, target, spec.rbw_hz);
        sumLin = sumLin + linP;
        rows(end+1) = struct('n', n, 'freq_hz', target, ...
            'power_db', dbP, 'power_lin', linP); %#ok<AGROW>
    end

    info = struct( ...
        'fundamental_db', 10*log10(max(fundLin, eps)), ...
        'harmonics',      struct2table(rows), ...
        'thd_db',         10*log10(max(sumLin / max(fundLin, eps), eps)), ...
        'thd_pct',        100 * sqrt(max(sumLin / max(fundLin, eps), 0)));
end

function [linP, dbP] = peakPower(f, P, fTarget, rbw)
    mask = abs(f - fTarget) <= max(rbw * 3, abs(f(2) - f(1)) * 3);
    if ~any(mask)
        linP = 0; dbP = -Inf; return;
    end
    sub = P(mask);
    [pkDB, ~] = max(sub);
    dbP  = pkDB;
    linP = 10^(pkDB/10);
end
