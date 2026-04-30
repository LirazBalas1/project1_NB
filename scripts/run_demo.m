function run_demo
%RUN_DEMO End-to-end smoke demo across every agent.
%
% Generates synthetic fixtures (CW, two-tone, QPSK, 16QAM, impaired tone),
% loads each one, and runs the full chain: importer → DSP → measurements
% → modulation → RFIC. Prints a one-line summary per measurement so you
% can sanity-check the pipeline visually.

    here = fileparts(mfilename('fullpath'));
    root = fileparts(here);
    addpath(root);
    addpath(fullfile(root, 'tests'));

    fs = 1e6;

    fprintf('=== liraz-vsa smoke demo ============================\n');

    % --- DSP / measurements on a CW tone -----------------------------
    n = (0:16383).';
    iq = 0.5 * exp(1j*2*pi*100e3/fs * n);
    cw = vsa_app.util.IQSignal(iq, fs, 'Source', 'demo:cw');

    spec = vsa_app.dsp.spectrum(cw, struct('NFFT', 16384, 'Window', 'hann', 'Units', 'dBFS'));
    peaks = vsa_app.measurements.peakSearch(spec, struct('N', 1));
    fprintf('[CW]      peak %.2f dBFS @ %.3g Hz, RBW = %.2f Hz, ENBW = %.3f bins\n', ...
        peaks.power(1), peaks.freq_hz(1), spec.rbw_hz, spec.enbw_bins);

    % --- Two-tone + SFDR + ACPR -------------------------------------
    tt = fixtures.twoTone(fs, 100e3, 250e3, 0.5, 0.05, 16384);
    spec2 = vsa_app.dsp.spectrum(tt, struct('NFFT', 16384, 'Window', 'hann'));
    sfdr = vsa_app.measurements.sfdr(spec2);
    fprintf('[TwoTone] SFDR %.2f dB (signal %.3g Hz, spur %.3g Hz)\n', ...
        sfdr.sfdr_db, sfdr.signal_freq_hz, sfdr.spur_freq_hz);

    % --- QPSK demod + EVM ------------------------------------------
    qpsk = fixtures.qpskSignal(fs, 8192, 20, 0);
    r = vsa_app.modulation.demod(qpsk, 'QPSK', struct('CorrectCFO', false));
    fprintf('[QPSK]    EVM %.2f%%   MER %.2f dB   (target ~10%% at SNR=20 dB)\n', ...
        r.evm_rms_pct, r.mer_db);

    % --- 16-QAM demod ----------------------------------------------
    q16 = fixtures.qamSignal(fs, 8192, 30, 16);
    r16 = vsa_app.modulation.demod(q16, '16QAM', struct('CorrectCFO', false));
    fprintf('[16QAM]   EVM %.2f%%   MER %.2f dB   (target ~3.16%% at SNR=30 dB)\n', ...
        r16.evm_rms_pct, r16.mer_db);

    % --- RFIC: injected impairments --------------------------------
    impaired = fixtures.impairedIQ(fs, 100e3, struct( ...
        'GainImb_dB', 0.5, 'PhaseErr_deg', 2, ...
        'DCOffsetI', 0.02, 'LOLeak_dBFS', -40));
    dc  = vsa_app.rfic.dcOffset(impaired);
    iqi = vsa_app.rfic.iqImbalance(impaired, 100e3);
    irr = vsa_app.rfic.imageRejection(impaired, 100e3);
    lol = vsa_app.rfic.loLeakage(impaired);
    fprintf('[RFIC]    DC %.4f I, gain imb %.3f dB, phase %.3f°, IRR %.2f dB, LO leak %.2f dBc\n', ...
        dc.I_mean, iqi.gainImbalance_dB, iqi.phaseError_deg, ...
        irr.irr_db, lol.leakage_dBc);

    % --- Tier check ------------------------------------------------
    fprintf('[Tier]    AD9361 capture under Essentials? %d (1 = within envelope)\n', ...
        vsa_app.util.Tier.check('Essentials', cw, 16384));

    fprintf('=== demo complete ===================================\n');
end
