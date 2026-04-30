classdef MeasurementsTests < matlab.unittest.TestCase

    methods (TestClassSetup)
        function setupPath(testCase)
            here = fileparts(mfilename('fullpath'));
            projectRoot = fileparts(here);
            origPath = addpath(projectRoot, here);
            testCase.addTeardown(@() path(origPath));
        end
    end

    methods (Test)

        function testPeakSearchTwoTone(testCase)
            fs = 1e6; N = 16384;
            signal = fixtures.twoTone(fs, 100e3, 250e3, 0.5, 0.3, N);
            spec = vsa_app.dsp.spectrum(signal, struct('NFFT', N, 'Window', 'hann'));
            peaks = vsa_app.measurements.peakSearch(spec, struct('N', 4));
            testCase.verifyGreaterThanOrEqual(height(peaks), 2);
            testCase.verifyTrue(any(abs(peaks.freq_hz - 100e3) < spec.rbw_hz * 5));
            testCase.verifyTrue(any(abs(peaks.freq_hz - 250e3) < spec.rbw_hz * 5));
        end

        function testChannelPowerCW(testCase)
            % Single tone amplitude A → channel power ≈ A^2 in dBFS = 20log10(A).
            fs = 1e6; N = 16384; A = 0.5;
            n = (0:N-1).';
            iq = A * exp(1j*2*pi*100e3/fs*n);
            signal = vsa_app.util.IQSignal(iq, fs);

            spec = vsa_app.dsp.spectrum(signal, ...
                struct('NFFT', N, 'Window', 'hann', 'Units', 'dBFS/Hz'));
            P = vsa_app.measurements.channelPower(spec, 100e3, 20e3);

            expected = 20*log10(A);
            testCase.verifyEqual(P, expected, 'AbsTol', 0.5);
        end

        function testOBWGaussianNoise(testCase)
            fs = 1e6; N = 4096*8;
            rng(0);
            iq = (randn(N,1) + 1j*randn(N,1)) / sqrt(2);
            signal = vsa_app.util.IQSignal(iq, fs);
            spec = vsa_app.dsp.computePSD(signal, ...
                struct('SegmentLength', 4096, 'Window', 'hann', 'Units', 'dBFS/Hz'));
            info = vsa_app.measurements.obw(spec, 99);
            % Flat noise covering full fs: OBW-99 ≈ 0.99 * fs.
            testCase.verifyEqual(info.bw_hz, 0.99 * fs, 'RelTol', 0.05);
        end

        function testSFDRTwoTone(testCase)
            fs = 1e6; N = 16384;
            signal = fixtures.twoTone(fs, 100e3, 250e3, 0.5, 0.05, N);  % 20 dB difference
            spec = vsa_app.dsp.spectrum(signal, struct('NFFT', N, 'Window', 'hann'));
            info = vsa_app.measurements.sfdr(spec);
            % Stronger tone is signal, weaker tone is the spur.
            testCase.verifyEqual(info.sfdr_db, 20*log10(0.5/0.05), 'AbsTol', 1.0);
        end

        function testACPRSymmetric(testCase)
            % Symmetric two-tone around DC: adj channels equal main + 0 ratio.
            fs = 1e6; N = 16384;
            signal = fixtures.twoTone(fs, 50e3, -50e3, 0.5, 0.5, N);
            spec = vsa_app.dsp.spectrum(signal, ...
                struct('NFFT', N, 'Window', 'hann', 'Units', 'dBFS/Hz'));
            % Main channel at DC, span 10 kHz (no power), adj at ±50 kHz.
            channelDef = struct(...
                'MainCenter', 0, 'MainBW', 5e3, ...
                'AdjOffsets', [-50e3; 50e3], 'AdjBW', 10e3);
            out = vsa_app.measurements.acpr(spec, channelDef);
            testCase.verifyEqual(out.adj_dB(1), out.adj_dB(2), 'AbsTol', 1.0);
        end
    end
end
