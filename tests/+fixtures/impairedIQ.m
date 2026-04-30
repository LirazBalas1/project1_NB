function signal = impairedIQ(fs, fToneHz, opts)
%IMPAIREDIQ Single-tone with optional DC offset, IQ imbalance, and LO leakage.
%
% opts (all optional):
%   N            : default 16384
%   Amplitude    : default 0.5
%   DCOffsetI    : default 0
%   DCOffsetQ    : default 0
%   GainImb_dB   : default 0  (applied to Q channel)
%   PhaseErr_deg : default 0  (applied to Q channel)
%   LOLeak_dBFS  : default -Inf (DC tone amplitude in dBFS; -Inf = none)

    if nargin < 3 || isempty(opts), opts = struct(); end
    fields = {'N', 16384; 'Amplitude', 0.5; 'DCOffsetI', 0; 'DCOffsetQ', 0; ...
              'GainImb_dB', 0; 'PhaseErr_deg', 0; 'LOLeak_dBFS', -Inf};
    for k = 1:size(fields, 1)
        if ~isfield(opts, fields{k,1}) || isempty(opts.(fields{k,1}))
            opts.(fields{k,1}) = fields{k,2};
        end
    end

    N = opts.N;
    A = opts.Amplitude;
    n = (0:N-1).';

    g_lin = 10^(opts.GainImb_dB/20);
    eps_rad = opts.PhaseErr_deg * pi / 180;

    I = A * cos(2*pi*fToneHz/fs * n);
    Q = A * g_lin * sin(2*pi*fToneHz/fs * n + eps_rad);

    I = I + opts.DCOffsetI;
    Q = Q + opts.DCOffsetQ;

    if isfinite(opts.LOLeak_dBFS)
        leak = 10^(opts.LOLeak_dBFS/20);
        I = I + leak;   % static DC = LO leakage at 0 Hz
    end

    iq = complex(I, Q);
    signal = vsa_app.util.IQSignal(iq, fs, ...
        'Source', 'synthetic:impaired', ...
        'Meta', struct('fTone', fToneHz, 'amp', A, ...
                       'gainImb_dB', opts.GainImb_dB, ...
                       'phaseErr_deg', opts.PhaseErr_deg, ...
                       'dcI', opts.DCOffsetI, 'dcQ', opts.DCOffsetQ, ...
                       'loLeak_dBFS', opts.LOLeak_dBFS));
end
