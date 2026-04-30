function [iqOut, info] = lockCarrier(iqIn, fs, M, opts)
%LOCKCARRIER Iterative carrier lock — keep refining until residual converges.
%
% [iqOut, info] = lockCarrier(iqIn, fs, M, opts)
%
% Inputs:
%   iqIn : Nx1 complex received samples (already at symbol rate).
%   fs   : sample rate of iqIn [Hz].
%   M    : M-th-power code for fineCFO (2/4/8).
%
% opts (struct, all optional):
%   MaxIters         : default 50
%   CfoToleranceHz   : default max(1e-3, fs/N * 1e-3)  ≈ 1e-3 of FFT bin
%   EvmDeltaTol      : default 1e-4 (linear EVM, ~0.01 percentage points)
%   StallPatience    : default 3   (consecutive non-improving iters)
%   ShrinkOnOscillate: default 0.5 (multiplied into step on sign flip)
%   Reference        : reference constellation for EVM gating (optional —
%                      if empty, EVM stall criterion is skipped)
%
% Returns:
%   iqOut : Nx1 derotated samples
%   info  : struct with fields
%       cfo_total_hz    : total accumulated CFO removed
%       cfo_residual_hz : last delta_cfo magnitude (estimate of remainder)
%       iterations      : number of loop iterations executed
%       converged       : true if any of the convergence criteria fired
%       evm_history     : Kx1 EVM_RMS per iter (NaN if no Reference)
%       cfo_history     : Kx1 cumulative CFO per iter

    if nargin < 4 || isempty(opts), opts = struct(); end
    N = numel(iqIn);

    defaults = struct( ...
        'MaxIters',          50, ...
        'CfoToleranceHz',    [], ...
        'EvmDeltaTol',       1e-4, ...
        'StallPatience',     3, ...
        'ShrinkOnOscillate', 0.5, ...
        'Reference',         []);
    opts = mergeDefaults(opts, defaults);

    if isempty(opts.CfoToleranceHz)
        opts.CfoToleranceHz = max(1e-3, fs / max(N, 1) * 1e-3);
    end

    iqOut = iqIn(:);
    cfoTotal = 0;
    step = 1.0;
    dfPrev = 0;

    cfoHist = zeros(opts.MaxIters, 1);
    evmHist = nan(opts.MaxIters, 1);

    stallCount = 0;
    evmPrev = Inf;
    converged = false;
    iter = 0;
    df = 0;

    for iter = 1:opts.MaxIters
        df = fineCFO(iqOut, fs, M);

        % Oscillation detection: shrink the correction step.
        if iter > 1 && sign(df) ~= 0 && sign(dfPrev) ~= 0 && sign(df) ~= sign(dfPrev)
            step = step * opts.ShrinkOnOscillate;
        end

        applied = df * step;
        iqOut = derotate(iqOut, fs, applied);
        cfoTotal = cfoTotal + applied;
        cfoHist(iter) = cfoTotal;
        dfPrev = df;

        % EVM-based stall gating (optional).
        if ~isempty(opts.Reference)
            p = mean(abs(iqOut).^2);
            if p > 0
                normIq = iqOut / sqrt(p);
            else
                normIq = iqOut;
            end
            decisions = symbolDecide(normIq, opts.Reference);
            evmInfo = vsa_app.modulation.evm(normIq, decisions);
            evmHist(iter) = evmInfo.evm_rms;

            if (evmPrev - evmInfo.evm_rms) < opts.EvmDeltaTol
                stallCount = stallCount + 1;
            else
                stallCount = 0;
            end
            evmPrev = evmInfo.evm_rms;
        end

        % Primary convergence: residual delta below tolerance.
        if abs(df) < opts.CfoToleranceHz
            converged = true;
            break;
        end

        % Secondary convergence: EVM stalled for StallPatience iters.
        if ~isempty(opts.Reference) && stallCount >= opts.StallPatience
            converged = true;
            break;
        end
    end

    info = struct( ...
        'cfo_total_hz',    cfoTotal, ...
        'cfo_residual_hz', df, ...
        'iterations',      iter, ...
        'converged',       converged, ...
        'evm_history',     evmHist(1:iter), ...
        'cfo_history',     cfoHist(1:iter));
end

function s = mergeDefaults(s, d)
    fns = fieldnames(d);
    for k = 1:numel(fns)
        f = fns{k};
        if ~isfield(s, f) || isempty(s.(f))
            s.(f) = d.(f);
        end
    end
end
