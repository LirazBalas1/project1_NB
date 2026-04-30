function signal = loadIQ(filename, opts)
%LOADIQ Load I/Q samples from file into a normalized IQSignal struct.
%
% signal = vsa_app.importers.loadIQ(filename, opts)
%
% opts is a struct with the following fields (all optional unless noted):
%   Format       : 'auto' | 'csv' | 'txt' | 'mat' | 'bin' | 'hex'   (default 'auto')
%   Layout       : 'IQ' | 'QI' | 'interleavedIQ' | 'interleavedQI'  (default depends on format)
%   SampleType   : 'int8'|'int12'|'int14'|'int16'|'int24'|'int32'|
%                  'uint*'|'float32'|'float64'                       (binary/hex)
%   Endian       : 'little' (default) | 'big'                        (binary)
%   HeaderBytes  : skip N bytes at start of binary file              (default 0)
%   HeaderLines  : skip N lines at start of csv/txt                  (default 0)
%   Fs           : sample rate [Hz] — REQUIRED
%   Fc           : center frequency [Hz]                             (default NaN)
%   Normalize    : true (default) — scale to [-1, 1] full-scale
%   MatVarI/MatVarQ : variable names for .mat (or MatVarComplex for one complex var)
%   HexWidth     : bits per sample for hex                           (default 16)
%
% Returns IQSignal struct (see vsa_app.util.IQSignal).

    if nargin < 2 || isempty(opts)
        opts = struct();
    end
    opts = applyDefaults(opts);

    if ~isfield(opts, 'Fs') || isempty(opts.Fs)
        error('loadIQ:missingFs', 'opts.Fs (sample rate in Hz) is required.');
    end

    if strcmpi(opts.Format, 'auto')
        opts.Format = vsa_app.importers.detectFormat(filename);
    end

    switch lower(opts.Format)
        case 'csv'
            signal = vsa_app.importers.loadCSV(filename, opts);
        case 'txt'
            signal = vsa_app.importers.loadTXT(filename, opts);
        case 'mat'
            signal = vsa_app.importers.loadMAT(filename, opts);
        case 'bin'
            signal = vsa_app.importers.loadBIN(filename, opts);
        case 'hex'
            signal = vsa_app.importers.loadHEX(filename, opts);
        otherwise
            error('loadIQ:unknownFormat', 'Unknown Format "%s".', opts.Format);
    end
end

function opts = applyDefaults(opts)
    defaults = struct( ...
        'Format',      'auto', ...
        'Layout',      'interleavedIQ', ...
        'SampleType',  'int16', ...
        'Endian',      'little', ...
        'HeaderBytes', 0, ...
        'HeaderLines', 0, ...
        'Fs',          [], ...
        'Fc',          NaN, ...
        'Normalize',   true, ...
        'MatVarI',     'I', ...
        'MatVarQ',     'Q', ...
        'MatVarComplex', '', ...
        'HexWidth',    16);
    fns = fieldnames(defaults);
    for k = 1:numel(fns)
        f = fns{k};
        if ~isfield(opts, f) || (ischar(defaults.(f)) && isempty(opts.(f)))
            opts.(f) = defaults.(f);
        end
    end
end
