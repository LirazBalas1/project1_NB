function info = evm(symbols, reference)
%EVM Error Vector Magnitude (RMS, peak) and MER given received and decision symbols.
%
% symbols   : Nx1 complex received (post timing recovery)
% reference : Nx1 complex decided symbols (already on-grid)
%
% Returns struct:
%   evm_rms   : sqrt(mean(|s - sref|^2) / mean(|sref|^2))   (linear, 0..1)
%   evm_peak  : max |s - sref| / sqrt(mean(|sref|^2))
%   evm_rms_pct, evm_peak_pct
%   mer_db    : -20*log10(evm_rms)

    symbols   = symbols(:);
    reference = reference(:);
    err = symbols - reference;

    refPower = mean(abs(reference).^2);
    if refPower <= 0
        error('evm:zeroRef', 'Reference symbol average power is zero.');
    end

    rms  = sqrt(mean(abs(err).^2) / refPower);
    peak = max(abs(err)) / sqrt(refPower);

    info = struct( ...
        'evm_rms',      rms, ...
        'evm_peak',     peak, ...
        'evm_rms_pct',  rms * 100, ...
        'evm_peak_pct', peak * 100, ...
        'mer_db',       -20 * log10(max(rms, eps)));
end
