function info = iqImbalance(signal, fToneHz, opts)
%IQIMBALANCE Estimate gain (dB) and phase (deg) imbalance from a single-tone capture.
%
% Method: assume baseband single-tone signal of form
%   I(n) = a*cos(2*pi*f*n/fs + phi)
%   Q(n) = b*sin(2*pi*f*n/fs + phi + epsilon)
% then:
%   gain imbalance (dB) = 20*log10(b/a)
%   phase error (deg)   = epsilon * 180/pi
%
% Estimation: project onto cos/sin reference at fTone:
%   a*cos(phi)        = (2/N)*Σ I cos
%   a*sin(phi)        = (2/N)*Σ I sin
%   b*cos(phi+eps)    = (2/N)*Σ Q sin
%   b*sin(phi+eps)    = -(2/N)*Σ Q cos
%
% opts:
%   IRR (logical, default true) — also compute predicted IRR from g, eps:
%     IRR = 10*log10((1 + 2g cos(eps) + g^2) / (1 - 2g cos(eps) + g^2))
%     where g = b/a (linear).

    if nargin < 3 || isempty(opts), opts = struct(); end
    if ~isfield(opts, 'IRR'), opts.IRR = true; end

    iq = signal.iq(:);
    N  = numel(iq);
    n  = (0:N-1).';
    c  = cos(2*pi*fToneHz/signal.fs * n);
    s  = sin(2*pi*fToneHz/signal.fs * n);

    I = real(iq);
    Q = imag(iq);

    aCosPhi   =  (2/N) * sum(I .* c);
    aSinPhi   = -(2/N) * sum(I .* s);   % note sign: cos(phi)/-sin(phi)
    bSinPhiEps =  (2/N) * sum(Q .* s);
    bCosPhiEps =  (2/N) * sum(Q .* c);

    a   = hypot(aCosPhi, aSinPhi);
    phi = atan2(aSinPhi, aCosPhi);

    b      = hypot(bSinPhiEps, bCosPhiEps);
    phiEps = atan2(bCosPhiEps, bSinPhiEps);   % gives (phi + eps)
    epsilon = wrapToPi(phiEps - phi);

    g_lin = b / max(a, eps);
    gainImb_dB    = 20 * log10(g_lin);
    phaseError_deg = epsilon * 180 / pi;

    info = struct( ...
        'gainImbalance_dB',   gainImb_dB, ...
        'phaseError_deg',     phaseError_deg, ...
        'phi_rad',            phi);

    if opts.IRR
        c_eps = cos(epsilon);
        irr = 10 * log10( (1 + 2*g_lin*c_eps + g_lin^2) / ...
                          max(1 - 2*g_lin*c_eps + g_lin^2, eps) );
        info.predicted_IRR_dB = irr;
    end
end

function y = wrapToPi(x)
    y = mod(x + pi, 2*pi) - pi;
end
