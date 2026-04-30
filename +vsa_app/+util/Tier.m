classdef Tier
%TIER VSA capability tiers, modeled on Keysight VSA licensing levels.
%
% Levels:
%   Essentials  : up to 160 MHz BW,  NFFT up to 65,536
%   Standard    : up to 2.16 GHz BW, NFFT up to 131,072
%   Advanced    : unlimited BW,      NFFT up to 409,601
%
% Tiers are advisory: Tier.check() emits warnings, never errors. Use them
% to remind users when a setup exceeds the practical envelope of a given
% license tier (the underlying code itself has no built-in cap).

    properties (Constant)
        Essentials = struct('name', 'Essentials', 'maxBW', 160e6,  'maxNFFT', 65536)
        Standard   = struct('name', 'Standard',   'maxBW', 2.16e9, 'maxNFFT', 131072)
        Advanced   = struct('name', 'Advanced',   'maxBW', Inf,    'maxNFFT', 409601)
    end

    methods (Static)
        function info = byName(name)
            switch lower(strtrim(char(name)))
                case 'essentials', info = vsa_app.util.Tier.Essentials;
                case 'standard',   info = vsa_app.util.Tier.Standard;
                case 'advanced',   info = vsa_app.util.Tier.Advanced;
                otherwise
                    error('Tier:unknown', 'Unknown tier "%s". Use Essentials/Standard/Advanced.', name);
            end
        end

        function result = check(tier, signal, nfft)
        %CHECK Warn if signal BW or NFFT exceed the tier's envelope.
        %
        % tier   : tier struct OR tier name string
        % signal : IQSignal (uses .fs as the sampled BW for complex IQ)
        % nfft   : optional, NFFT being used
        %
        % Returns logical: true if everything is within tier.

            if ischar(tier) || isstring(tier)
                tier = vsa_app.util.Tier.byName(tier);
            end

            ok = true;
            bw = signal.fs;   % complex IQ → fs equals analysis BW
            if bw > tier.maxBW
                warning('Tier:bandwidthExceeded', ...
                    '[%s] Sample rate %.3g Hz exceeds tier max BW %.3g Hz.', ...
                    tier.name, bw, tier.maxBW);
                ok = false;
            end
            if nargin >= 3 && ~isempty(nfft) && nfft > tier.maxNFFT
                warning('Tier:nfftExceeded', ...
                    '[%s] NFFT %d exceeds tier max %d.', ...
                    tier.name, nfft, tier.maxNFFT);
                ok = false;
            end
            result = ok;
        end

        function rbwHz = resolution(signal, nfft, windowName)
        %RESOLUTION Effective RBW = ENBW(window) * Fs / NFFT.
            if nargin < 3, windowName = 'hann'; end
            win = vsa_app.dsp.window(windowName, nfft);
            rbwHz = win.enbw * signal.fs / nfft;
        end
    end
end
