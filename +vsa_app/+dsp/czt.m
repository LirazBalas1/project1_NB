function X = czt(x, M, fs, fStart, fSpan)
%CZT Chirp Z-transform (Bluestein) for narrow-band zoom FFT.
%
% X = vsa_app.dsp.czt(x, M, fs, fStart, fSpan)
%
% Computes M frequency samples uniformly spaced over [fStart, fStart+fSpan)
% Hz. This lets you "zoom" into a narrow band of an x[n] sampled at fs,
% with per-bin resolution fSpan/M (independent of length(x)).
%
% Inputs:
%   x      : Nx1 complex (or real) time series
%   M      : number of output frequency points
%   fs     : sample rate of x [Hz]
%   fStart : starting frequency [Hz] (may be negative)
%   fSpan  : total span [Hz] (>0)
%
% Returns:
%   X      : Mx1 complex spectrum, X(k) = sum_{n=0..N-1} x(n) e^{-j2π f_k n / fs}
%            with f_k = fStart + (k-1)*fSpan/M.
%
% Implementation: Rabiner–Schafer Bluestein method. Uses FFT-based linear
% convolution; cost is O((N+M) log(N+M)).
%
% Reference: Rabiner, Schafer, Rader (1969), "The Chirp z-Transform Algorithm".

    x = x(:);
    N = numel(x);

    if M <= 0 || fSpan <= 0 || fs <= 0
        error('czt:badArgs', 'M, fSpan, fs must all be positive.');
    end

    % Map to complex points on the unit circle.
    %   A = exp(+j 2π fStart / fs)            (start point)
    %   W = exp(-j 2π (fSpan/M) / fs)         (per-bin step)
    % Then X(k) = sum_n x(n) A^{-n} W^{n*k}
    A = exp( 1j * 2*pi * fStart / fs);
    W = exp(-1j * 2*pi * (fSpan / M) / fs);

    n = (0:N-1).';
    k = (0:M-1).';

    % Bluestein decomposition: n*k = (n^2 + k^2 - (k-n)^2) / 2
    chirpN = W.^((n.^2) / 2);              % Nx1
    chirpK = W.^((k.^2) / 2);              % Mx1
    y = x .* (A.^(-n)) .* chirpN;          % Nx1

    % Convolve y with conj-chirp h(m) = W^{-(m^2)/2} for m = -(N-1)..(M-1).
    L = 2^nextpow2(N + M - 1);
    h = zeros(L, 1);
    % h indices: m = -(N-1) .. (M-1), put at positions 1 .. (N+M-1)
    mIdx = (-(N-1) : (M-1)).';
    hVals = W.^( -(mIdx.^2) / 2 );
    h(1:numel(hVals)) = hVals;

    yPad = zeros(L, 1);
    yPad(1:N) = y;

    conv = ifft(fft(yPad) .* fft(h));
    % Pick samples corresponding to m = 0 .. M-1, which start at index N
    % (because h(1) corresponds to m=-(N-1), so m=0 is at position N).
    g = conv(N : N + M - 1);

    X = chirpK .* g;
end
