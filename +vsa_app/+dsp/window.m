function info = window(name, N, varargin)
%WINDOW Build a window plus its CG / NG / ENBW properties.
%
% info = vsa_app.dsp.window(name, N, ...)
%
% name : 'rect' | 'hann' | 'hamming' | 'blackman' | 'flattop' | 'kaiser'
% N    : length in samples
%
% Name-value:
%   'Beta' (kaiser only, default 8.6)
%
% Returns:
%   info.w        : column vector window of length N
%   info.name     : char
%   info.cg       : coherent gain = mean(w)
%   info.ng       : noise gain    = mean(w.^2)
%   info.enbw     : equivalent noise bandwidth in BINS = N * ng / cg^2
%
% RBW in Hz is enbw * Fs / N (the per-bin spacing scaled by ENBW).

    p = inputParser();
    p.addRequired('name', @(x) ischar(x) || isstring(x));
    p.addRequired('N', @(x) isnumeric(x) && isscalar(x) && x > 0 && x == round(x));
    p.addParameter('Beta', 8.6, @(x) isnumeric(x) && isscalar(x));
    p.parse(name, N, varargin{:});

    name = lower(char(p.Results.name));
    N    = double(p.Results.N);
    n    = (0:N-1).';

    switch name
        case 'rect'
            w = ones(N, 1);
        case 'hann'
            w = 0.5 - 0.5 * cos(2*pi*n/(N-1));
        case 'hamming'
            w = 0.54 - 0.46 * cos(2*pi*n/(N-1));
        case 'blackman'
            w = 0.42 - 0.5*cos(2*pi*n/(N-1)) + 0.08*cos(4*pi*n/(N-1));
        case 'flattop'
            % Heinzel/Rüdiger/Schilling SFT3F (3-term flat-top), normalized.
            a0 = 0.26526;
            a1 = 0.5;
            a2 = 0.23474;
            w  = a0 - a1*cos(2*pi*n/(N-1)) + a2*cos(4*pi*n/(N-1));
        case 'kaiser'
            beta = p.Results.Beta;
            alpha = (N-1)/2;
            arg   = beta * sqrt(1 - ((n - alpha)/alpha).^2);
            w     = besseli(0, arg) / besseli(0, beta);
        otherwise
            error('window:unknown', 'Unknown window "%s".', name);
    end

    cg = mean(w);
    ng = mean(w.^2);
    % ENBW in bins = N * sum(w^2) / (sum w)^2 = ng / cg^2.
    % Reference: Heinzel, Rüdiger, Schilling (2002), eq. (15).
    enbw = ng / cg^2;

    info = struct('w', w, 'name', name, 'cg', cg, 'ng', ng, 'enbw', enbw);
end
