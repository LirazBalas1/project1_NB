function [delta, magRef] = parabolicPeak(magVec, k)
%PARABOLICPEAK Sub-bin peak refinement via 3-point quadratic fit on log-mag.
%
% [delta, magRef] = vsa_app.dsp.parabolicPeak(magVec, k)
%
% magVec : Nx1 magnitude (or |X|) vector (real, non-negative)
% k      : 1-based index of the integer-bin peak
%
% Returns:
%   delta  : fractional bin offset in (-0.5, 0.5). True peak ≈ k + delta.
%   magRef : refined log10-magnitude at the interpolated peak.
%
% Method (Quinn / Macleod): fit a parabola through the log10-magnitudes of
% the three samples (k-1, k, k+1) and locate its vertex. log-magnitudes are
% guarded against zero by adding eps before the log.
%
% Edge handling: if k==1 or k==N, returns delta=0 and magRef=log10(|m(k)|+eps).

    magVec = magVec(:);
    N = numel(magVec);
    if k < 1 || k > N
        error('parabolicPeak:badIndex', 'k=%d out of range [1, %d].', k, N);
    end

    if k == 1 || k == N
        delta  = 0;
        magRef = log10(abs(magVec(k)) + eps);
        return;
    end

    L = log10(abs(magVec(k-1)) + eps);
    M = log10(abs(magVec(k))   + eps);
    R = log10(abs(magVec(k+1)) + eps);

    denom = L - 2*M + R;
    if denom == 0
        delta = 0;
    else
        delta = 0.5 * (L - R) / denom;
        % clip to (-0.5, 0.5) — should already be in range for a true peak.
        if delta >  0.5, delta =  0.5; end
        if delta < -0.5, delta = -0.5; end
    end

    magRef = M - 0.25 * (L - R) * delta;
end
