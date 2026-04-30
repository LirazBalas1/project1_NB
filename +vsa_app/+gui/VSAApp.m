classdef VSAApp < handle
%VSAAPP Programmatic uifigure-based Vector Signal Analyzer GUI.
%
% app = vsa_app.gui.VSAApp() opens the figure with five tabs:
%   Import / Spectrum / Measurements / Modulation / RFIC
%
% Each tab calls the corresponding +vsa_app subpackage; the GUI itself
% holds no DSP. State is kept in app.Signal (the currently-loaded IQSignal)
% and app.Spec (most recently computed spectrum).

    properties
        Figure
        Tabs
        Signal      = []
        Spec        = []
        StatusLabel
        % Import controls
        FilePathField; FormatDD; LayoutDD; SampleTypeDD; EndianDD; FsField
        HeaderField;  NormalizeCheck; LoadButton; PreviewTable
        % Spectrum controls
        NFFTField; WindowDD; UnitsDD; ComputeBtn; SpectrumAxes
        % Measurements
        MeasTable; ChanCenterField; ChanSpanField; ChanPowerLbl
        OBWPctField; OBWLbl; SFDRLbl
        % Modulation
        SchemeDD; SpsField; DemodBtn; ConstAxes; EVMLbl; MERLbl; CFOLbl
        % RFIC
        ToneField; RFICTable; RFICRunBtn
    end

    methods
        function app = VSAApp()
            app.Figure = uifigure('Name', 'VSA — liraz-vsa', ...
                'Position', [100 100 1280 800], 'Color', [0.12 0.12 0.14]);

            app.Tabs = uitabgroup(app.Figure, ...
                'Position', [10 40 1260 750]);

            buildImportTab(app);
            buildSpectrumTab(app);
            buildMeasurementsTab(app);
            buildModulationTab(app);
            buildRFICTab(app);

            app.StatusLabel = uilabel(app.Figure, ...
                'Position', [10 10 1260 22], ...
                'Text', 'Ready.', ...
                'FontColor', [0.9 0.9 0.9]);
        end

        function delete(app)
            if isvalid(app.Figure), delete(app.Figure); end
        end
    end

    methods (Access = private)

        function buildImportTab(app)
            t = uitab(app.Tabs, 'Title', 'Import');
            yTop = 700;

            uilabel(t, 'Position', [20 yTop 80 22], 'Text', 'File:');
            app.FilePathField = uieditfield(t, 'text', ...
                'Position', [110 yTop 800 22]);
            uibutton(t, 'Position', [920 yTop 100 22], 'Text', 'Browse…', ...
                'ButtonPushedFcn', @(~,~) onBrowse(app));

            grid = {{'Format','FormatDD',{'auto','bin','csv','txt','mat','hex'}}, ...
                    {'Layout','LayoutDD',{'interleavedIQ','interleavedQI','IQ','QI'}}, ...
                    {'SampleType','SampleTypeDD',{'int16','int8','int12','int14','int24','int32', ...
                                                   'uint8','uint16','float32','float64'}}, ...
                    {'Endian','EndianDD',{'little','big'}}};
            for k = 1:numel(grid)
                row = grid{k};
                uilabel(t, 'Position', [20 yTop-30*k 100 22], 'Text', row{1});
                app.(row{2}) = uidropdown(t, ...
                    'Position', [120 yTop-30*k 200 22], 'Items', row{3});
            end

            uilabel(t, 'Position', [340 yTop-30 80 22], 'Text', 'Fs (Hz):');
            app.FsField = uieditfield(t, 'numeric', ...
                'Position', [420 yTop-30 160 22], 'Value', 1e6);
            uilabel(t, 'Position', [340 yTop-60 100 22], 'Text', 'Header bytes:');
            app.HeaderField = uieditfield(t, 'numeric', ...
                'Position', [440 yTop-60 140 22], 'Value', 0);
            app.NormalizeCheck = uicheckbox(t, ...
                'Position', [340 yTop-90 200 22], ...
                'Text', 'Normalize to [-1, 1]', 'Value', true);

            app.LoadButton = uibutton(t, 'Position', [20 yTop-150 200 30], ...
                'Text', 'Load file', 'ButtonPushedFcn', @(~,~) onLoad(app));

            uilabel(t, 'Position', [20 yTop-180 200 22], 'Text', 'First-samples preview:');
            app.PreviewTable = uitable(t, ...
                'Position', [20 yTop-440 1200 250]);
        end

        function buildSpectrumTab(app)
            t = uitab(app.Tabs, 'Title', 'Spectrum');
            uilabel(t, 'Position', [20 700 80 22], 'Text', 'NFFT:');
            app.NFFTField = uieditfield(t, 'numeric', ...
                'Position', [100 700 120 22], 'Value', 4096);
            uilabel(t, 'Position', [240 700 80 22], 'Text', 'Window:');
            app.WindowDD = uidropdown(t, 'Position', [320 700 140 22], ...
                'Items', {'hann','hamming','blackman','flattop','kaiser','rect'});
            uilabel(t, 'Position', [480 700 80 22], 'Text', 'Units:');
            app.UnitsDD = uidropdown(t, 'Position', [560 700 140 22], ...
                'Items', {'dBFS','dBFS/Hz','dBm','dBm/Hz'});
            app.ComputeBtn = uibutton(t, 'Position', [720 700 140 22], ...
                'Text', 'Compute spectrum', 'ButtonPushedFcn', @(~,~) onCompute(app));

            app.SpectrumAxes = uiaxes(t, 'Position', [20 50 1220 630]);
            xlabel(app.SpectrumAxes, 'Frequency [Hz]');
            ylabel(app.SpectrumAxes, 'Power');
            grid(app.SpectrumAxes, 'on');
        end

        function buildMeasurementsTab(app)
            t = uitab(app.Tabs, 'Title', 'Measurements');

            uibutton(t, 'Position', [20 700 200 28], ...
                'Text', 'Peak search (top 5)', ...
                'ButtonPushedFcn', @(~,~) onPeakSearch(app));
            app.MeasTable = uitable(t, 'Position', [20 530 600 160]);

            uilabel(t, 'Position', [650 700 110 22], 'Text', 'Chan center [Hz]:');
            app.ChanCenterField = uieditfield(t, 'numeric', ...
                'Position', [770 700 120 22], 'Value', 0);
            uilabel(t, 'Position', [900 700 90 22], 'Text', 'Chan span [Hz]:');
            app.ChanSpanField = uieditfield(t, 'numeric', ...
                'Position', [990 700 120 22], 'Value', 1e5);
            uibutton(t, 'Position', [650 670 200 28], ...
                'Text', 'Channel power', ...
                'ButtonPushedFcn', @(~,~) onChanPower(app));
            app.ChanPowerLbl = uilabel(t, 'Position', [650 640 460 22], ...
                'Text', 'channel power: --');

            uilabel(t, 'Position', [650 600 110 22], 'Text', 'OBW pct:');
            app.OBWPctField = uieditfield(t, 'numeric', ...
                'Position', [770 600 80 22], 'Value', 99);
            uibutton(t, 'Position', [650 570 200 28], ...
                'Text', 'OBW', 'ButtonPushedFcn', @(~,~) onOBW(app));
            app.OBWLbl = uilabel(t, 'Position', [650 540 460 22], 'Text', 'OBW: --');

            uibutton(t, 'Position', [650 500 200 28], ...
                'Text', 'SFDR', 'ButtonPushedFcn', @(~,~) onSFDR(app));
            app.SFDRLbl = uilabel(t, 'Position', [650 470 460 22], 'Text', 'SFDR: --');
        end

        function buildModulationTab(app)
            t = uitab(app.Tabs, 'Title', 'Modulation');
            uilabel(t, 'Position', [20 700 80 22], 'Text', 'Scheme:');
            app.SchemeDD = uidropdown(t, 'Position', [100 700 140 22], ...
                'Items', {'QPSK','BPSK','8PSK','16QAM','64QAM','256QAM'});
            uilabel(t, 'Position', [260 700 80 22], 'Text', 'Sps:');
            app.SpsField = uieditfield(t, 'numeric', 'Position', [340 700 100 22], 'Value', 1);
            app.DemodBtn = uibutton(t, 'Position', [460 700 140 22], ...
                'Text', 'Demod', 'ButtonPushedFcn', @(~,~) onDemod(app));

            app.ConstAxes = uiaxes(t, 'Position', [20 80 700 600]);
            xlabel(app.ConstAxes, 'I'); ylabel(app.ConstAxes, 'Q'); axis(app.ConstAxes, 'equal');
            grid(app.ConstAxes, 'on');

            app.EVMLbl = uilabel(t, 'Position', [760 600 400 28], 'Text', 'EVM RMS: --');
            app.MERLbl = uilabel(t, 'Position', [760 560 400 28], 'Text', 'MER: --');
            app.CFOLbl = uilabel(t, 'Position', [760 520 400 28], 'Text', 'CFO: --');
        end

        function buildRFICTab(app)
            t = uitab(app.Tabs, 'Title', 'RFIC');
            uilabel(t, 'Position', [20 700 80 22], 'Text', 'Tone [Hz]:');
            app.ToneField = uieditfield(t, 'numeric', 'Position', [100 700 140 22], 'Value', 100e3);
            app.RFICRunBtn = uibutton(t, 'Position', [260 700 200 22], ...
                'Text', 'Run AD9361 measurements', ...
                'ButtonPushedFcn', @(~,~) onRFIC(app));
            app.RFICTable = uitable(t, 'Position', [20 80 800 600]);
        end

        % --------------- Callbacks --------------------------------------

        function onBrowse(app)
            [fn, pn] = uigetfile({'*.bin;*.dat;*.iq;*.csv;*.txt;*.mat;*.hex', ...
                                  'I/Q files'});
            if isnumeric(fn), return; end
            app.FilePathField.Value = fullfile(pn, fn);
            figure(app.Figure);
        end

        function onLoad(app)
            opts = struct( ...
                'Format',      app.FormatDD.Value, ...
                'Layout',      app.LayoutDD.Value, ...
                'SampleType',  app.SampleTypeDD.Value, ...
                'Endian',      app.EndianDD.Value, ...
                'Fs',          app.FsField.Value, ...
                'HeaderBytes', app.HeaderField.Value, ...
                'Normalize',   app.NormalizeCheck.Value);
            try
                app.Signal = vsa_app.importers.loadIQ(app.FilePathField.Value, opts);
                T = vsa_app.importers.previewIQ(app.FilePathField.Value, opts, 16);
                app.PreviewTable.Data = T;
                app.StatusLabel.Text = sprintf('Loaded %d samples @ %g Hz.', ...
                    numel(app.Signal.iq), app.Signal.fs);
            catch err
                app.StatusLabel.Text = ['ERROR: ' err.message];
            end
        end

        function onCompute(app)
            if isempty(app.Signal)
                app.StatusLabel.Text = 'No signal loaded.';
                return;
            end
            try
                opts = struct('NFFT', app.NFFTField.Value, ...
                    'Window', app.WindowDD.Value, 'Units', app.UnitsDD.Value);
                app.Spec = vsa_app.dsp.spectrum(app.Signal, opts);
                cla(app.SpectrumAxes);
                plot(app.SpectrumAxes, app.Spec.f, app.Spec.P);
                ylabel(app.SpectrumAxes, app.Spec.units);
                app.StatusLabel.Text = sprintf( ...
                    'Spectrum: NFFT=%d, RBW=%.3g Hz, ENBW=%.3f bins.', ...
                    app.Spec.nfft, app.Spec.rbw_hz, app.Spec.enbw_bins);
            catch err
                app.StatusLabel.Text = ['ERROR: ' err.message];
            end
        end

        function onPeakSearch(app)
            if isempty(app.Spec), app.StatusLabel.Text = 'Compute spectrum first.'; return; end
            peaks = vsa_app.measurements.peakSearch(app.Spec, struct('N', 5));
            app.MeasTable.Data = peaks;
        end

        function onChanPower(app)
            if isempty(app.Spec), app.StatusLabel.Text = 'Compute spectrum first.'; return; end
            P = vsa_app.measurements.channelPower(app.Spec, ...
                app.ChanCenterField.Value, app.ChanSpanField.Value);
            app.ChanPowerLbl.Text = sprintf('channel power: %.2f %s', P, app.Spec.units);
        end

        function onOBW(app)
            if isempty(app.Spec), return; end
            info = vsa_app.measurements.obw(app.Spec, app.OBWPctField.Value);
            app.OBWLbl.Text = sprintf('OBW-%g: %.3g Hz [%g .. %g]', ...
                app.OBWPctField.Value, info.bw_hz, info.f_low_hz, info.f_high_hz);
        end

        function onSFDR(app)
            if isempty(app.Spec), return; end
            info = vsa_app.measurements.sfdr(app.Spec);
            app.SFDRLbl.Text = sprintf('SFDR: %.2f dB (sig %.3g Hz, spur %.3g Hz)', ...
                info.sfdr_db, info.signal_freq_hz, info.spur_freq_hz);
        end

        function onDemod(app)
            if isempty(app.Signal), app.StatusLabel.Text = 'No signal loaded.'; return; end
            opts = struct('Sps', app.SpsField.Value);
            r = vsa_app.modulation.demod(app.Signal, app.SchemeDD.Value, opts);
            cla(app.ConstAxes);
            scatter(app.ConstAxes, real(r.symbols), imag(r.symbols), 6, 'filled'); hold(app.ConstAxes, 'on');
            scatter(app.ConstAxes, real(r.reference), imag(r.reference), 80, 'r', '+');
            hold(app.ConstAxes, 'off');
            axis(app.ConstAxes, 'equal');
            app.EVMLbl.Text = sprintf('EVM RMS: %.2f%%   peak: %.2f%%', r.evm_rms_pct, r.evm_peak_pct);
            app.MERLbl.Text = sprintf('MER: %.2f dB', r.mer_db);
            app.CFOLbl.Text = sprintf('CFO: %.3g Hz', r.cfo_hz);
        end

        function onRFIC(app)
            if isempty(app.Signal), return; end
            ft = app.ToneField.Value;
            dc  = vsa_app.rfic.dcOffset(app.Signal);
            iqi = vsa_app.rfic.iqImbalance(app.Signal, ft);
            lol = vsa_app.rfic.loLeakage(app.Signal);
            irr = vsa_app.rfic.imageRejection(app.Signal, ft);
            rows = {
                'DC offset (dBFS)',          dc.dcOffset_dBFS;
                'I mean',                    dc.I_mean;
                'Q mean',                    dc.Q_mean;
                'Gain imbalance (dB)',       iqi.gainImbalance_dB;
                'Phase error (deg)',         iqi.phaseError_deg;
                'Predicted IRR (dB)',        iqi.predicted_IRR_dB;
                'Measured IRR (dB)',         irr.irr_db;
                'LO leakage (dBc)',          lol.leakage_dBc;
            };
            T = cell2table(rows, 'VariableNames', {'measurement','value'});
            app.RFICTable.Data = T;
        end
    end
end
