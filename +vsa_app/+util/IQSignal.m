function signal = IQSignal(iq, fs, varargin)
%IQSIGNAL Construct and validate an IQ signal struct.
%
% Required:
%   iq : complex column vector
%   fs : sample rate [Hz], positive scalar
%
% Name-value (optional):
%   Fc     : center frequency [Hz] (default NaN)
%   Source : char (default '')
%   Bits   : original sample width (default NaN)
%   Meta   : struct (default struct())

    p = inputParser();
    p.addRequired('iq', @(x) isnumeric(x) && ~isreal(x) || isnumeric(x));
    p.addRequired('fs', @(x) isnumeric(x) && isscalar(x) && x > 0);
    p.addParameter('Fc', NaN, @(x) isnumeric(x) && isscalar(x));
    p.addParameter('Source', '', @(x) ischar(x) || isstring(x));
    p.addParameter('Bits', NaN, @(x) isnumeric(x) && isscalar(x));
    p.addParameter('Meta', struct(), @isstruct);
    p.parse(iq, fs, varargin{:});

    iq = p.Results.iq;
    % Promote real-typed input to complex so `isreal(signal.iq)` is false
    % downstream and FFTs behave consistently. (Avoids version-dependent
    % isreal semantics for complex-typed-but-zero arrays.)
    if isa(iq, 'double') || isa(iq, 'single')
        iq = complex(iq);
    end
    if ~iscolumn(iq)
        iq = iq(:);
    end

    signal = struct( ...
        'iq',     iq, ...
        'fs',     double(p.Results.fs), ...
        'fc',     double(p.Results.Fc), ...
        'source', char(p.Results.Source), ...
        'bits',   double(p.Results.Bits), ...
        'meta',   p.Results.Meta);
end
