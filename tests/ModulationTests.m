classdef ModulationTests < matlab.unittest.TestCase

    methods (TestClassSetup)
        function setupPath(testCase)
            here = fileparts(mfilename('fullpath'));
            projectRoot = fileparts(here);
            origPath = addpath(projectRoot, here);
            testCase.addTeardown(@() path(origPath));
        end
    end

    methods (Test)

        function testReferenceUnitPower(testCase)
            schemes = {'BPSK','QPSK','8PSK','16QAM','64QAM','256QAM'};
            for k = 1:numel(schemes)
                pts = vsa_app.modulation.referenceConstellation(schemes{k});
                testCase.verifyEqual(mean(abs(pts).^2), 1, ...
                    'AbsTol', 1e-9, sprintf('Unit power failed for %s', schemes{k}));
            end
        end

        function testQPSK_NoNoiseEVMNearZero(testCase)
            signal = fixtures.qpskSignal(1e6, 4096, Inf, 0);
            r = vsa_app.modulation.demod(signal, 'QPSK', struct('CorrectCFO', false));
            testCase.verifyLessThan(r.evm_rms_pct, 0.5);
            testCase.verifyGreaterThan(r.mer_db, 40);
        end

        function testQPSK_AtKnownSNR(testCase)
            % QPSK at 20 dB SNR → EVM ≈ 10% (theory: EVM = 10^(-SNR/20)).
            signal = fixtures.qpskSignal(1e6, 8192, 20, 0);
            r = vsa_app.modulation.demod(signal, 'QPSK', struct('CorrectCFO', false));
            testCase.verifyEqual(r.evm_rms_pct, 10, 'AbsTol', 1.5);
        end

        function testQPSK_CFOCorrection(testCase)
            % Inject 1 kHz CFO at fs=1MHz; demod with CorrectCFO should recover.
            signal = fixtures.qpskSignal(1e6, 8192, 30, 1e3);
            r = vsa_app.modulation.demod(signal, 'QPSK', struct('CorrectCFO', true));
            testCase.verifyEqual(abs(r.cfo_hz), 1e3, 'AbsTol', 50);
            testCase.verifyLessThan(r.evm_rms_pct, 4);
        end

        function test16QAM_AtKnownSNR(testCase)
            % 16-QAM at 30 dB SNR → EVM ≈ 3.16%.
            signal = fixtures.qamSignal(1e6, 8192, 30, 16);
            r = vsa_app.modulation.demod(signal, '16QAM', struct('CorrectCFO', false));
            testCase.verifyEqual(r.evm_rms_pct, 3.16, 'AbsTol', 1.0);
        end

        function test64QAM_AtKnownSNR(testCase)
            % 64-QAM at 35 dB SNR → EVM ≈ 1.78%.
            signal = fixtures.qamSignal(1e6, 16384, 35, 64);
            r = vsa_app.modulation.demod(signal, '64QAM', struct('CorrectCFO', false));
            testCase.verifyEqual(r.evm_rms_pct, 1.78, 'AbsTol', 0.6);
        end

        function testQPSK_FineCFO_SubBinAccuracy(testCase)
            % Non-bin CFO. Old single-shot coarseCFO is bin-quantized at
            % Fs/(N*M) ≈ 1e6/(8192*4) = 30 Hz; with the iterative lock and
            % parabolic interp we expect well below 1 Hz.
            cfoTrue = 1234.567;
            signal = fixtures.qpskSignal(1e6, 8192, 30, cfoTrue);
            r = vsa_app.modulation.demod(signal, 'QPSK', ...
                struct('CorrectCFO', true, 'MaxLockIters', 50));
            testCase.verifyEqual(abs(r.cfo_hz), cfoTrue, 'AbsTol', 1.0);
        end

        function testLockCarrier_Converges_5kHz(testCase)
            signal = fixtures.qpskSignal(1e6, 8192, 25, 5e3);
            r = vsa_app.modulation.demod(signal, 'QPSK', ...
                struct('CorrectCFO', true, 'MaxLockIters', 50));
            testCase.verifyTrue(r.lock_converged);
            testCase.verifyLessThanOrEqual(r.lock_iterations, 50);
            testCase.verifyLessThan(abs(r.cfo_residual_hz), 5);
            testCase.verifyLessThan(r.evm_rms_pct, 7);
        end

        function testLockCarrier_NoOscillationAtZeroCFO(testCase)
            signal = fixtures.qpskSignal(1e6, 8192, 30, 0);
            r = vsa_app.modulation.demod(signal, 'QPSK', ...
                struct('CorrectCFO', true, 'MaxLockIters', 50));
            % With near-zero CFO, the loop should bail out well before MaxIters.
            testCase.verifyLessThanOrEqual(r.lock_iterations, 10);
            testCase.verifyTrue(r.lock_converged);
        end

        function testBackwardsCompat_NoCFOFlag(testCase)
            % CorrectCFO=false → no lock loop runs, but new fields still
            % exist (NaN / 0 / false / []).
            signal = fixtures.qpskSignal(1e6, 4096, 25, 0);
            r = vsa_app.modulation.demod(signal, 'QPSK', ...
                struct('CorrectCFO', false));
            testCase.verifyTrue(isnan(r.cfo_hz));
            testCase.verifyEqual(r.lock_iterations, 0);
            testCase.verifyFalse(r.lock_converged);
        end

        function testEVMInternalConsistency(testCase)
            % evm() called directly must match demod() output for same data.
            signal = fixtures.qpskSignal(1e6, 4096, 25, 0);
            r = vsa_app.modulation.demod(signal, 'QPSK', struct('CorrectCFO', false));
            ev = vsa_app.modulation.evm(r.symbols, r.decisions);
            testCase.verifyEqual(r.evm_rms, ev.evm_rms, 'AbsTol', 1e-9);
        end
    end
end
