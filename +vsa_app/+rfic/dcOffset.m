function info = dcOffset(signal)
%DCOFFSET Mean DC level on I and Q channels.
%
% Returns struct with:
%   I_mean / Q_mean   : raw means (in normalized full-scale units)
%   magnitude         : |meanI + j*meanQ|
%   dcOffset_dBFS     : 20*log10(magnitude)

    iq = signal.iq(:);
    I = real(iq);
    Q = imag(iq);
    I_mean = mean(I);
    Q_mean = mean(Q);
    mag = sqrt(I_mean^2 + Q_mean^2);

    info = struct( ...
        'I_mean',         I_mean, ...
        'Q_mean',         Q_mean, ...
        'magnitude',      mag, ...
        'dcOffset_dBFS',  20 * log10(max(mag, eps)));
end
