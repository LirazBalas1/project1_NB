function out = psdScaling(X, win, fs, units, refImpedance, refFullScaleDBM)
%PSDSCALING Convert raw FFT output to power spectrum / PSD in requested units.
%
% X    : FFT output of windowed segment (column vector, length N)
% win  : struct from vsa_app.dsp.window (provides cg, ng, enbw, w)
% fs   : sample rate [Hz]
% units: 'lin_PS' | 'lin_PSD' | 'dBFS' | 'dBFS/Hz' | 'dBm' | 'dBm/Hz'
% refImpedance, refFullScaleDBM : used only for dBm variants
%
% Returns column vector of same length as X.
%
% Conventions (Heinzel/Rüdiger/Schilling 2002):
%   S1 = sum(w)     = N * cg
%   S2 = sum(w.^2)  = N * ng
%   PS  = |X|^2 / S1^2          (V^2, per-tone amplitude useful for sines)
%   PSD = |X|^2 / (fs * S2)     (V^2/Hz, useful for broadband noise)

    N  = numel(X);
    S1 = N * win.cg;
    S2 = N * win.ng;
    mag2 = abs(X).^2;

    PS  = mag2 / (S1^2);
    PSD = mag2 / (fs * S2);

    switch lower(units)
        case 'lin_ps'
            out = PS;
        case 'lin_psd'
            out = PSD;
        case 'dbfs'
            out = 10 * log10(max(PS, eps));
        case {'dbfs/hz', 'dbfshz'}
            out = 10 * log10(max(PSD, eps));
        case 'dbm'
            % dBFS + offset. Offset is the user-calibrated full-scale dBm value.
            % If user supplies refImpedance only (no refFullScaleDBM), assume
            % 0 dBFS is full-scale sine into refImpedance:
            %   P_W (peak)  = 1 / refImpedance   (peak voltage = 1, V^2 / Ω → W)
            %   P_W (mean)  = 0.5 / refImpedance (sine RMS^2 = peak^2 / 2)
            %   refFsDBM    = 10*log10(P_W * 1000) = 10*log10(500/refImpedance)
            offset = resolveFsDBM(refImpedance, refFullScaleDBM);
            out = 10 * log10(max(PS, eps)) + offset;
        case {'dbm/hz', 'dbmhz'}
            offset = resolveFsDBM(refImpedance, refFullScaleDBM);
            out = 10 * log10(max(PSD, eps)) + offset;
        otherwise
            error('psdScaling:badUnits', 'Unknown units "%s".', units);
    end
end

function offset = resolveFsDBM(refImpedance, refFullScaleDBM)
    if ~isnan(refFullScaleDBM)
        offset = refFullScaleDBM;
    else
        offset = 10 * log10(500 / refImpedance);
    end
end
