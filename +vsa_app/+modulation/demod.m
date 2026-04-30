function result = demod(signal, scheme, opts)
%DEMOD Demodulate an IQSignal under a known constellation and report EVM/MER/CFO.
%
% result = vsa_app.modulation.demod(signal, scheme, opts)
%
% scheme : 'BPSK' | 'QPSK' | '8PSK' | '16QAM' | '64QAM' | '256QAM'
%
% opts (all optional):
%   Sps       : samples per symbol in input (default 1 — already symbol-rate)
%   CorrectCFO: true (default) — coarse 4th-power CFO + derotate
%   Normalize : true (default) — scale received so mean(|s|^2) = 1
%
% v1 LIMITATIONS:
%   - No matched filter (assume input already pulse-shaped/symbol-decimated).
%   - No timing recovery (Sps>1 just picks center samples).
%   - No equalizer.
% These are documented and expected for future iterations.
%
% Returns struct:
%   symbols      : received symbols (after CFO correction & normalization)
%   decisions    : nearest-reference decisions
%   reference    : full constellation
%   evm_rms / evm_peak / mer_db / cfo_hz / scheme

    if nargin < 3 || isempty(opts), opts = struct(); end
    if ~isfield(opts, 'Sps'),        opts.Sps = 1; end
    if ~isfield(opts, 'CorrectCFO'), opts.CorrectCFO = true; end
    if ~isfield(opts, 'Normalize'),  opts.Normalize = true; end

    iq = signal.iq(:);

    % Down-sample to symbol rate (center sample of each Sps block).
    if opts.Sps > 1
        offset = floor(opts.Sps/2) + 1;
        iq = iq(offset:opts.Sps:end);
        symbolFs = signal.fs / opts.Sps;
    else
        symbolFs = signal.fs;
    end

    % Coarse CFO using M-th power.
    schemeUC = upper(strtrim(char(scheme)));
    M = mPower(schemeUC);
    cfoHz = NaN;
    if opts.CorrectCFO && M > 1
        cfoHz = coarseCFO(iq, symbolFs, M);
        iq = derotate(iq, symbolFs, cfoHz);
    end

    if opts.Normalize
        p = mean(abs(iq).^2);
        if p > 0, iq = iq / sqrt(p); end
    end

    reference = vsa_app.modulation.referenceConstellation(schemeUC);
    decisions = symbolDecide(iq, reference);

    evmInfo = vsa_app.modulation.evm(iq, decisions);

    result = struct( ...
        'symbols',      iq, ...
        'decisions',    decisions, ...
        'reference',    reference, ...
        'evm_rms',      evmInfo.evm_rms, ...
        'evm_peak',     evmInfo.evm_peak, ...
        'evm_rms_pct',  evmInfo.evm_rms_pct, ...
        'evm_peak_pct', evmInfo.evm_peak_pct, ...
        'mer_db',       evmInfo.mer_db, ...
        'cfo_hz',       cfoHz, ...
        'scheme',       schemeUC);
end

function M = mPower(scheme)
    switch scheme
        case 'BPSK'
            M = 2;
        case {'QPSK', '16QAM', '64QAM', '256QAM'}
            M = 4;
        case '8PSK'
            M = 8;
        otherwise
            M = 4;
    end
end
