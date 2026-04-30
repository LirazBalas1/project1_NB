classdef DSPTests < matlab.unittest.TestCase
%DSPTESTS Verify window math, spectrum scaling, and Welch averaging.

    methods (TestClassSetup)
        function setupPath(testCase)
            here = fileparts(mfilename('fullpath'));
            projectRoot = fileparts(here);
            origPath = addpath(projectRoot, here);
            testCase.addTeardown(@() path(origPath));
        end
    end

    methods (Test)

        function testWindowENBW_Hann(testCase)
            % Theoretical Hann ENBW = 1.5 bins.
            info = vsa_app.dsp.window('hann', 1024);
            testCase.verifyEqual(info.enbw, 1.5, 'AbsTol', 0.01);
        end

        function testWindowENBW_Rect(testCase)
            info = vsa_app.dsp.window('rect', 1024);
            testCase.verifyEqual(info.enbw, 1.0, 'AbsTol', 1e-9);
        end

        function testWindowENBW_FlatTop(testCase)
            % SFT3F flat-top ENBW ≈ 3.77.
            info = vsa_app.dsp.window('flattop', 4096);
            testCase.verifyGreaterThan(info.enbw, 3.5);
            testCase.verifyLessThan(info.enbw, 4.0);
        end

        function testWindowENBW_Hamming(testCase)
            % Hamming ENBW ≈ 1.36.
            info = vsa_app.dsp.window('hamming', 4096);
            testCase.verifyEqual(info.enbw, 1.36, 'AbsTol', 0.02);
        end

        function testCWPeakBinAndAmplitude(testCase)
            fs = 1e6; f0 = 100e3; N = 4096; A = 0.5;
            n  = (0:N-1).';
            iq = A * exp(1j * 2*pi*f0/fs * n);
            signal = vsa_app.util.IQSignal(iq, fs);

            opts = struct('NFFT', N, 'Window', 'hann', 'Units', 'dBFS', 'Centered', true);
            spec = vsa_app.dsp.spectrum(signal, opts);

            % Peak should be at +f0 in centered axis.
            [~, idx] = max(spec.P);
            testCase.verifyEqual(spec.f(idx), f0, 'AbsTol', fs/N + 1);

            % Peak power should equal A^2 in dBFS = 20*log10(A) dB.
            expected_dB = 20 * log10(A);
            testCase.verifyEqual(spec.P(idx), expected_dB, 'AbsTol', 0.05);
        end

        function testCWPeakWithRectWindow(testCase)
            % Rectangular window: peak power exactly A^2 at exact-bin tone.
            fs = 1e6; N = 4096;
            f0 = round(N * 0.1) * fs / N;   % exact bin
            A  = 1;
            n  = (0:N-1).';
            iq = A * exp(1j * 2*pi*f0/fs * n);
            signal = vsa_app.util.IQSignal(iq, fs);

            opts = struct('NFFT', N, 'Window', 'rect', 'Units', 'lin_PS', 'Centered', false);
            spec = vsa_app.dsp.spectrum(signal, opts);
            testCase.verifyEqual(max(spec.P), A^2, 'AbsTol', 1e-9);
        end

        function testParsevalPSD(testCase)
            % For a windowed PSD, integral over freq should ~equal mean power.
            % Use rect window so PSD is exact: sum(|X|^2/(fs*N)) * df = mean(|x|^2)
            fs = 1e6; N = 4096;
            rng(0);
            iq = (randn(N,1) + 1j*randn(N,1)) / sqrt(2);  % unit-power complex Gaussian
            signal = vsa_app.util.IQSignal(iq, fs);

            opts = struct('NFFT', N, 'Window', 'rect', 'Units', 'lin_PSD', 'Centered', false);
            spec = vsa_app.dsp.spectrum(signal, opts);
            df = fs / N;
            psd_total = sum(spec.P) * df;
            mean_power = mean(abs(iq).^2);
            testCase.verifyEqual(psd_total, mean_power, 'RelTol', 0.05);
        end

        function testPSDvsPSConsistency(testCase)
            % PSD * ENBW_Hz should equal PS at the peak bin (within window leakage).
            fs = 1e6; f0 = 250e3; N = 4096; A = 0.7;
            n  = (0:N-1).';
            iq = A * exp(1j * 2*pi*f0/fs * n);
            signal = vsa_app.util.IQSignal(iq, fs);

            optsPS  = struct('NFFT', N, 'Window', 'hann', 'Units', 'lin_PS', 'Centered', false);
            optsPSD = struct('NFFT', N, 'Window', 'hann', 'Units', 'lin_PSD', 'Centered', false);
            specPS  = vsa_app.dsp.spectrum(signal, optsPS);
            specPSD = vsa_app.dsp.spectrum(signal, optsPSD);

            ENBW_Hz = specPSD.enbw_hz;
            % At any bin: PS = PSD * ENBW_Hz when frequency is exact-bin;
            % use peak which dominates.
            [~, idx] = max(specPS.P);
            testCase.verifyEqual(specPS.P(idx), specPSD.P(idx) * ENBW_Hz, 'RelTol', 0.05);
        end

        function testWelchAveragingReducesVariance(testCase)
            fs = 1e6; N = 64*4096;  % long capture
            rng(1);
            iq = (randn(N,1) + 1j*randn(N,1)) / sqrt(2);
            signal = vsa_app.util.IQSignal(iq, fs);

            optsSingle = struct('SegmentLength', N, 'Averages', 1, ...
                'Window', 'rect', 'Units', 'lin_PSD', 'Overlap', 0);
            optsAvg = struct('SegmentLength', 4096, 'Averages', 'auto', ...
                'Window', 'rect', 'Units', 'lin_PSD', 'Overlap', 0.5);
            specS = vsa_app.dsp.computePSD(signal, optsSingle);
            specA = vsa_app.dsp.computePSD(signal, optsAvg);

            testCase.verifyLessThan(std(specA.P), std(specS.P));
            testCase.verifyGreaterThan(specA.averages, 30);
        end

        function testNFFTOddSize(testCase)
            % MATLAB's fft handles arbitrary lengths via mixed-radix.
            % Confirm a non-power-of-2 NFFT (like Keysight Advanced 409601) works.
            fs = 1e6; N = 4096; f0 = 100e3;
            n  = (0:N-1).';
            iq = exp(1j * 2*pi*f0/fs * n);
            signal = vsa_app.util.IQSignal(iq, fs);

            spec = vsa_app.dsp.spectrum(signal, struct('NFFT', 4001));
            testCase.verifyEqual(spec.nfft, 4001);
            testCase.verifyEqual(numel(spec.f), 4001);
        end

        function testSpectrogramShape(testCase)
            fs = 1e6; N = 16384; f0 = 100e3;
            n  = (0:N-1).';
            iq = exp(1j * 2*pi*f0/fs * n);
            signal = vsa_app.util.IQSignal(iq, fs);

            opts = struct('SegmentLength', 1024, 'Overlap', 0.5);
            out = vsa_app.dsp.spectrogram(signal, opts);

            testCase.verifyEqual(size(out.S, 1), 1024);
            % Frame count: floor((N - L)/step) + 1, step = 512
            expectedFrames = floor((N - 1024)/512) + 1;
            testCase.verifyEqual(size(out.S, 2), expectedFrames);
            testCase.verifyEqual(numel(out.t), expectedFrames);
        end
    end
end
