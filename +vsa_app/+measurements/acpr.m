function out = acpr(spec, channelDef)
%ACPR Adjacent-channel power ratio.
%
% out = vsa_app.measurements.acpr(spec, channelDef)
%
% channelDef fields (Hz):
%   MainCenter : center of main channel
%   MainBW     : main channel BW
%   AdjOffsets : column vector of adjacent-channel center offsets (Hz, can be ±)
%   AdjBW      : adjacent channel BW (scalar — same for all adj channels)
%
% Returns struct with:
%   main_dB       : main channel power in spectrum units
%   adj_dB        : column vector of adjacent powers
%   acpr_dB       : column vector of adj_dB - main_dB (negative for spec-good)

    main = vsa_app.measurements.channelPower(spec, channelDef.MainCenter, channelDef.MainBW);
    nAdj = numel(channelDef.AdjOffsets);
    adj = zeros(nAdj, 1);
    for k = 1:nAdj
        fc = channelDef.MainCenter + channelDef.AdjOffsets(k);
        adj(k) = vsa_app.measurements.channelPower(spec, fc, channelDef.AdjBW);
    end

    out = struct( ...
        'main_dB', main, ...
        'adj_dB',  adj, ...
        'acpr_dB', adj - main);
end
