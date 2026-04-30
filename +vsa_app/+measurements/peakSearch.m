function peaks = peakSearch(spec, opts)
%PEAKSEARCH Locate the top-N peaks in a spectrum, with minimum separation.
%
% peaks = vsa_app.measurements.peakSearch(spec, opts)
%
% spec : struct from vsa_app.dsp.spectrum / computePSD (uses spec.f, spec.P)
% opts (all optional):
%   N                : number of peaks to return (default 5)
%   MinSeparationHz  : exclusion zone after each peak (default rbw_hz * 5)
%   ThresholdDB      : ignore peaks below noise floor + threshold (default 6)
%
% Returns table with columns: rank, freq_hz, power, snr_db.
% (`power` keeps spec.units; snr_db is relative to median of spec.P.)

    if nargin < 2 || isempty(opts), opts = struct(); end
    if ~isfield(opts, 'N'),               opts.N = 5; end
    if ~isfield(opts, 'MinSeparationHz') || isempty(opts.MinSeparationHz)
        opts.MinSeparationHz = spec.rbw_hz * 5;
    end
    if ~isfield(opts, 'ThresholdDB'),     opts.ThresholdDB = 6; end

    f = spec.f(:);
    P = spec.P(:);

    noiseFloor = median(P);
    peaks = struct('rank', {}, 'freq_hz', {}, 'power', {}, 'snr_db', {});

    available = true(size(P));
    for k = 1:opts.N
        candidate = P;
        candidate(~available) = -Inf;
        [pk, idx] = max(candidate);
        if ~isfinite(pk) || pk < noiseFloor + opts.ThresholdDB
            break;
        end
        peaks(end+1) = struct( ...
            'rank',    k, ...
            'freq_hz', f(idx), ...
            'power',   pk, ...
            'snr_db',  pk - noiseFloor); %#ok<AGROW>
        % Mask out neighborhood
        mask = abs(f - f(idx)) <= opts.MinSeparationHz;
        available(mask) = false;
    end

    if isempty(peaks)
        peaks = table('Size', [0 4], 'VariableTypes', ...
            {'double','double','double','double'}, ...
            'VariableNames', {'rank','freq_hz','power','snr_db'});
    else
        peaks = struct2table(peaks);
    end
end
