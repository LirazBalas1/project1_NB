function P_dB = channelPower(spec, fc, span)
%CHANNELPOWER Integrated channel power between fc - span/2 and fc + span/2.
%
% P_dB = vsa_app.measurements.channelPower(spec, fc, span)
%
% Works on PSD spectra (units 'dBFS/Hz' or 'lin_PSD' or 'dBm/Hz') and on
% power-spectrum spectra (units 'dBFS' / 'lin_PS' / 'dBm') with appropriate
% ENBW correction so the result is *channel power*, not bin power.

    if nargin < 3, error('channelPower:args', 'Usage: channelPower(spec, fc, span)'); end

    f = spec.f(:);
    P = spec.P(:);
    units = lower(spec.units);

    % Convert to linear power per bin.
    switch units
        case {'dbfs', 'dbm'}
            lin = 10.^(P/10);                       % linear power per bin
        case {'lin_ps'}
            lin = P;
        case {'dbfs/hz', 'dbm/hz'}
            % PSD in dB-per-Hz, multiply by bin width Hz
            df = abs(f(2) - f(1));
            lin = 10.^(P/10) * df;                  % linear power per bin (=PSD*df)
        case {'lin_psd'}
            df = abs(f(2) - f(1));
            lin = P * df;
        otherwise
            error('channelPower:units', 'Unsupported units "%s".', spec.units);
    end

    inBand = f >= (fc - span/2) & f <= (fc + span/2);
    if ~any(inBand)
        error('channelPower:emptyBand', ...
            'No spectrum samples inside [%g, %g] Hz.', fc - span/2, fc + span/2);
    end
    chanLin = sum(lin(inBand));

    % For power-spectrum (non-PSD) units, divide by ENBW_bins to remove the
    % inflation introduced by window noise gain when summing bins of a
    % broadband signal. (For pure tones this is unnecessary, but for
    % channel power on noise-like signals it matters.)
    if ismember(units, {'dbfs', 'dbm', 'lin_ps'})
        chanLin = chanLin / spec.enbw_bins;
    end

    if endsWith(units, 'm') || endsWith(units, 'm/hz')
        % dBm reference
        P_dB = 10 * log10(max(chanLin, eps));
    else
        % dBFS reference
        P_dB = 10 * log10(max(chanLin, eps));
    end
end
