classdef ImporterTests < matlab.unittest.TestCase
%IMPORTERTESTS Verifies vsa_app.importers across CSV/TXT/MAT/BIN/HEX.
%
% Each format is tested by:
%   1. Loading a synthetic CW fixture at f0 = 100 kHz, fs = 1 MHz.
%   2. Asserting normalized amplitude is in [-1, 1] and matches the
%      ground-truth amplitude within tolerance.
%   3. Running an FFT and checking the peak bin lands at +f0 (or -f0 for
%      the I/Q-swap negative test).

    properties (Constant)
        TOL_AMPLITUDE = 0.01;   % normalized amplitude tolerance
    end

    properties
        Info        struct
        TempDir     char
        ExpectedBin double
        ExpectedAmp double
    end

    methods (TestClassSetup)
        function setupPath(testCase)
            here = fileparts(mfilename('fullpath'));
            projectRoot = fileparts(here);
            origPath = addpath(projectRoot, here);
            testCase.addTeardown(@() path(origPath));
        end

        function genFixtures(testCase)
            testCase.TempDir = tempname;
            mkdir(testCase.TempDir);
            testCase.addTeardown(@() rmdir(testCase.TempDir, 's'));
            testCase.Info = fixtures.generate(testCase.TempDir);

            n = testCase.Info.nSamples;
            testCase.ExpectedBin = round(testCase.Info.f0 / testCase.Info.fs * n);
            testCase.ExpectedAmp = testCase.Info.amplitudeFs;
        end
    end

    methods
        function verifyCwSignal(testCase, signal, expectNegativeFreq)
            if nargin < 3, expectNegativeFreq = false; end

            testCase.verifyEqual(numel(signal.iq), testCase.Info.nSamples);
            testCase.verifyEqual(signal.fs, testCase.Info.fs);

            amp = max(abs(signal.iq));
            testCase.verifyLessThanOrEqual(amp, 1 + testCase.TOL_AMPLITUDE);
            testCase.verifyEqual(amp, testCase.ExpectedAmp, ...
                'AbsTol', testCase.TOL_AMPLITUDE);

            X = fft(signal.iq);
            [~, peakIdx] = max(abs(X));
            peakBin0 = peakIdx - 1;  % 0-based
            if expectNegativeFreq
                expectedBin0 = numel(X) - testCase.ExpectedBin;
            else
                expectedBin0 = testCase.ExpectedBin;
            end
            testCase.verifyEqual(peakBin0, expectedBin0, ...
                sprintf('FFT peak landed at bin %d, expected %d.', peakBin0, expectedBin0));
        end
    end

    methods (Test)

        function testCSV(testCase)
            opts = struct('Format', 'csv', 'Layout', 'IQ', 'Fs', testCase.Info.fs);
            signal = vsa_app.importers.loadIQ(testCase.Info.csv, opts);
            testCase.verifyCwSignal(signal);
        end

        function testTXT(testCase)
            opts = struct('Format', 'txt', 'Layout', 'IQ', ...
                'Fs', testCase.Info.fs, 'HeaderLines', 1, ...
                'SampleType', 'int16');
            signal = vsa_app.importers.loadIQ(testCase.Info.txt, opts);
            testCase.verifyCwSignal(signal);
        end

        function testMAT(testCase)
            opts = struct('Format', 'mat', 'Layout', 'IQ', ...
                'Fs', testCase.Info.fs, 'MatVarI', 'I', 'MatVarQ', 'Q');
            signal = vsa_app.importers.loadIQ(testCase.Info.mat, opts);
            testCase.verifyCwSignal(signal);
        end

        function testBIN_int16_LE_IQ(testCase)
            opts = struct('Format', 'bin', 'Layout', 'interleavedIQ', ...
                'SampleType', 'int16', 'Endian', 'little', ...
                'Fs', testCase.Info.fs);
            signal = vsa_app.importers.loadIQ(testCase.Info.bin, opts);
            testCase.verifyCwSignal(signal);
            testCase.verifyEqual(signal.bits, 16);
        end

        function testBIN_headerSkip(testCase)
            opts = struct('Format', 'bin', 'Layout', 'interleavedIQ', ...
                'SampleType', 'int16', 'Endian', 'little', ...
                'HeaderBytes', 64, 'Fs', testCase.Info.fs);
            signal = vsa_app.importers.loadIQ(testCase.Info.bin_header, opts);
            testCase.verifyCwSignal(signal);
        end

        function testBIN_iqSwap(testCase)
            % File written as QI; loading with default IQ layout should put
            % the peak at -f0 instead of +f0 — this is exactly the diagnostic
            % we want users to recognize.
            opts = struct('Format', 'bin', 'Layout', 'interleavedIQ', ...
                'SampleType', 'int16', 'Endian', 'little', ...
                'Fs', testCase.Info.fs);
            signal = vsa_app.importers.loadIQ(testCase.Info.bin_qi, opts);
            testCase.verifyCwSignal(signal, true);
        end

        function testBIN_iqSwap_correctedByLayout(testCase)
            % Same file, but tell the importer it's QI: peak should land
            % back at +f0.
            opts = struct('Format', 'bin', 'Layout', 'interleavedQI', ...
                'SampleType', 'int16', 'Endian', 'little', ...
                'Fs', testCase.Info.fs);
            signal = vsa_app.importers.loadIQ(testCase.Info.bin_qi, opts);
            testCase.verifyCwSignal(signal);
        end

        function testBIN_endianMismatchProducesNoCleanPeak(testCase)
            % Read big-endian file as little-endian: spectrum should NOT
            % have a strong single peak at f0.
            opts = struct('Format', 'bin', 'Layout', 'interleavedIQ', ...
                'SampleType', 'int16', 'Endian', 'little', ...
                'Fs', testCase.Info.fs);
            signal = vsa_app.importers.loadIQ(testCase.Info.bin_be, opts);
            X = fft(signal.iq);
            [peakVal, peakIdx] = max(abs(X));
            energy = sum(abs(X).^2);
            peakFraction = peakVal^2 / energy;
            % A clean CW concentrates >90% of energy into one bin. With
            % endian flipped, this should be far below.
            testCase.verifyLessThan(peakFraction, 0.5, ...
                'Endian-flipped data appears to still be a clean tone.');
            % Also: the peak should NOT be at the expected bin.
            testCase.verifyNotEqual(peakIdx - 1, testCase.ExpectedBin);
        end

        function testHEX(testCase)
            opts = struct('Format', 'hex', 'Layout', 'interleavedIQ', ...
                'HexWidth', 16, 'Fs', testCase.Info.fs);
            signal = vsa_app.importers.loadIQ(testCase.Info.hex, opts);
            testCase.verifyCwSignal(signal);
            testCase.verifyEqual(signal.bits, 16);
        end

        function testPreviewTable(testCase)
            opts = struct('Format', 'bin', 'Layout', 'interleavedIQ', ...
                'SampleType', 'int16', 'Endian', 'little', ...
                'Fs', testCase.Info.fs);
            T = vsa_app.importers.previewIQ(testCase.Info.bin, opts, 8);
            testCase.verifyEqual(height(T), 8);
            testCase.verifyTrue(all(abs(T.I_norm) <= 1 + testCase.TOL_AMPLITUDE));
            testCase.verifyTrue(all(abs(T.Q_norm) <= 1 + testCase.TOL_AMPLITUDE));
            testCase.verifyTrue(iscell(T.I_hex));
            testCase.verifyEqual(numel(T.I_hex{1}), 4);  % 16-bit = 4 nibbles
        end

        function testFsRequired(testCase)
            opts = struct('Format', 'bin', 'Layout', 'interleavedIQ', ...
                'SampleType', 'int16', 'Endian', 'little');
            testCase.verifyError(...
                @() vsa_app.importers.loadIQ(testCase.Info.bin, opts), ...
                'loadIQ:missingFs');
        end

        function testFormatAutoDetect(testCase)
            opts = struct('Layout', 'IQ', 'Fs', testCase.Info.fs);
            signal = vsa_app.importers.loadIQ(testCase.Info.csv, opts);
            testCase.verifyCwSignal(signal);
        end
    end
end
