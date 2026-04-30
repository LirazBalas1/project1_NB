function out = units(value, fromUnits, toUnits, varargin)
%UNITS Convert between dBFS, dBFS/Hz, dBm, dBm/Hz, and linear power.
%
% out = vsa_app.util.units(value, fromUnits, toUnits, ...)
%
% Supported units: 'lin_PS', 'lin_PSD', 'dBFS', 'dBFS/Hz', 'dBm', 'dBm/Hz'.
%
% Name-value:
%   'RBW'           : bin width in Hz (required when crossing PS↔PSD)
%   'RefImpedance'  : Ω (default 50)
%   'RefFullScaleDBM' : 0 dBFS in dBm (default = 10*log10(500/RefImpedance))
%
% Examples:
%   pwr_lin = vsa_app.util.units(-10, 'dBFS', 'lin_PS')                 % 0.1
%   psd_dB  = vsa_app.util.units(-10, 'dBFS', 'dBFS/Hz', 'RBW', 1000)   % -40

    p = inputParser();
    p.addRequired('value');
    p.addRequired('fromUnits', @(x) ischar(x) || isstring(x));
    p.addRequired('toUnits',   @(x) ischar(x) || isstring(x));
    p.addParameter('RBW', NaN, @(x) isnumeric(x) && isscalar(x));
    p.addParameter('RefImpedance', 50, @(x) isnumeric(x) && isscalar(x) && x > 0);
    p.addParameter('RefFullScaleDBM', NaN, @(x) isnumeric(x) && isscalar(x));
    p.parse(value, fromUnits, toUnits, varargin{:});

    fu = canon(p.Results.fromUnits);
    tu = canon(p.Results.toUnits);
    refImp = p.Results.RefImpedance;
    fsdbm  = p.Results.RefFullScaleDBM;
    if isnan(fsdbm), fsdbm = 10*log10(500/refImp); end
    rbw = p.Results.RBW;

    % Step 1: convert to lin_PS (V^2)
    switch fu
        case 'lin_ps',    linPS = value;
        case 'lin_psd',   requireRBW(rbw, fu); linPS = value * rbw;
        case 'dbfs',      linPS = 10.^(value/10);
        case 'dbfs/hz',   requireRBW(rbw, fu); linPS = 10.^(value/10) * rbw;
        case 'dbm',       linPS = 10.^((value - fsdbm)/10);
        case 'dbm/hz',    requireRBW(rbw, fu); linPS = 10.^((value - fsdbm)/10) * rbw;
    end

    % Step 2: convert from lin_PS to target
    switch tu
        case 'lin_ps',    out = linPS;
        case 'lin_psd',   requireRBW(rbw, tu); out = linPS / rbw;
        case 'dbfs',      out = 10*log10(max(linPS, eps));
        case 'dbfs/hz',   requireRBW(rbw, tu); out = 10*log10(max(linPS / rbw, eps));
        case 'dbm',       out = 10*log10(max(linPS, eps)) + fsdbm;
        case 'dbm/hz',    requireRBW(rbw, tu); out = 10*log10(max(linPS / rbw, eps)) + fsdbm;
    end
end

function s = canon(u)
    s = lower(strtrim(char(u)));
    s = strrep(s, 'dbfshz', 'dbfs/hz');
    s = strrep(s, 'dbmhz',  'dbm/hz');
    valid = {'lin_ps','lin_psd','dbfs','dbfs/hz','dbm','dbm/hz'};
    if ~ismember(s, valid)
        error('units:bad', 'Unknown unit "%s".', u);
    end
end

function requireRBW(rbw, u)
    if isnan(rbw) || rbw <= 0
        error('units:rbw', 'RBW required for unit "%s".', u);
    end
end
