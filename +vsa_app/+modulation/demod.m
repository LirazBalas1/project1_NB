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
% Carrier lock is iterative: a coarse + sub-bin (parabolic-interpolated)
% CFO estimate is followed by derotate, then re-estimate of the residual.
% The loop continues until the residual is below CfoToleranceHz, EVM
% stalls, or MaxLockIters is reached. See lockCarrier for the full state.
%
% v1 LIMITATIONS:
%   - No matched filter (assume input already pulse-shaped/symbol-decimated).
%   - No timing recovery (Sps>1 just picks center samples).
%   - No equalizer.
% These are documented and expected for future iterations.
%
% Returns struct:
%   symbols          : received symbols (after CFO correction & normalization)
%   decisions        : nearest-reference decisions
%   reference        : full constellation
%   evm_rms / evm_peak / mer_db / scheme
%   cfo_hz           : total CFO removed by the lock loop
%   cfo_residual_hz  : last residual delta seen by the loop
%   lock_iterations  : how many lock iterations executed
%   lock_converged   : true if the loop hit a convergence criterion
%   evm_history      : EVM_RMS history across lock iterations (NaN if EVM gating disabled)

    if nargin < 3 || isempty(opts), opts = struct(); end
    if ~isfield(opts, 'Sps'),               opts.Sps = 1; end
    if ~isfield(opts, 'CorrectCFO'),        opts.CorrectCFO = true; end
    if ~isfield(opts, 'Normalize'),         opts.Normalize = true; end
    if ~isfield(opts, 'MaxLockIters'),      opts.MaxLockIters = 50; end
    if ~isfield(opts, 'CfoToleranceHz'),    opts.CfoToleranceHz = []; end
    if ~isfield(opts, 'EvmToleranceDelta'), opts.EvmToleranceDelta = 1e-4; end

    iq = signal.iq(:);

    % Down-sample to symbol rate (center sample of each Sps block).
    if opts.Sps > 1
        offset = floor(opts.Sps/2) + 1;
        iq = iq(offset:opts.Sps:end);
        symbolFs = signal.fs / opts.Sps;
    else
        symbolFs = signal.fs;
    end

    schemeUC  = upper(strtrim(char(scheme)));
    M         = mPower(schemeUC);
    reference = vsa_app.modulation.referenceConstellation(schemeUC);

    lockInfo = struct( ...
        'cfo_total_hz',    NaN, ...
        'cfo_residual_hz', NaN, ...
        'iterations',      0, ...
        'converged',       false, ...
        'evm_history',     [], ...
        'cfo_history',     []);

    if opts.CorrectCFO && M > 1
        lockOpts = struct( ...
            'MaxIters',       opts.MaxLockIters, ...
            'CfoToleranceHz', opts.CfoToleranceHz, ...
            'EvmDeltaTol',    opts.EvmToleranceDelta, ...
            'Reference',      reference);
        [iq, lockInfo] = lockCarrier(iq, symbolFs, M, lockOpts);
    end

    if opts.Normalize
        p = mean(abs(iq).^2);
        if p > 0, iq = iq / sqrt(p); end
    end

    decisions = symbolDecide(iq, reference);
    evmInfo   = vsa_app.modulation.evm(iq, decisions);

    result = struct( ...
        'symbols',         iq, ...
        'decisions',       decisions, ...
        'reference',       reference, ...
        'evm_rms',         evmInfo.evm_rms, ...
        'evm_peak',        evmInfo.evm_peak, ...
        'evm_rms_pct',     evmInfo.evm_rms_pct, ...
        'evm_peak_pct',    evmInfo.evm_peak_pct, ...
        'mer_db',          evmInfo.mer_db, ...
        'cfo_hz',          lockInfo.cfo_total_hz, ...
        'cfo_residual_hz', lockInfo.cfo_residual_hz, ...
        'lock_iterations', lockInfo.iterations, ...
        'lock_converged',  lockInfo.converged, ...
        'evm_history',     lockInfo.evm_history, ...
        'scheme',          schemeUC);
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
