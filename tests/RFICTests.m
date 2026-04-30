classdef RFICTests < matlab.unittest.TestCase

    methods (TestClassSetup)
        function setupPath(testCase)
            here = fileparts(mfilename('fullpath'));
            projectRoot = fileparts(here);
            origPath = addpath(projectRoot, here);
            testCase.addTeardown(@() path(origPath));
        end
    end

    methods (Test)

        function testDCOffsetInjection(testCase)
            signal = fixtures.impairedIQ(1e6, 100e3, ...
                struct('DCOffsetI', 0.05, 'DCOffsetQ', -0.02));
            info = vsa_app.rfic.dcOffset(signal);
            testCase.verifyEqual(info.I_mean, 0.05, 'AbsTol', 0.005);
            testCase.verifyEqual(info.Q_mean, -0.02, 'AbsTol', 0.005);
        end

        function testIQImbalance_GainOnly(testCase)
            % Inject 0.5 dB gain imbalance, expect to recover within 0.05 dB.
            signal = fixtures.impairedIQ(1e6, 100e3, ...
                struct('GainImb_dB', 0.5, 'PhaseErr_deg', 0));
            info = vsa_app.rfic.iqImbalance(signal, 100e3);
            testCase.verifyEqual(info.gainImbalance_dB, 0.5, 'AbsTol', 0.05);
            testCase.verifyEqual(info.phaseError_deg, 0, 'AbsTol', 0.5);
        end

        function testIQImbalance_PhaseOnly(testCase)
            % Inject 2° phase error, expect within 0.3°.
            signal = fixtures.impairedIQ(1e6, 100e3, ...
                struct('GainImb_dB', 0, 'PhaseErr_deg', 2));
            info = vsa_app.rfic.iqImbalance(signal, 100e3);
            testCase.verifyEqual(info.phaseError_deg, 2, 'AbsTol', 0.3);
            testCase.verifyEqual(info.gainImbalance_dB, 0, 'AbsTol', 0.05);
        end

        function testIQImbalance_Both(testCase)
            signal = fixtures.impairedIQ(1e6, 100e3, ...
                struct('GainImb_dB', 0.3, 'PhaseErr_deg', 1.5));
            info = vsa_app.rfic.iqImbalance(signal, 100e3);
            testCase.verifyEqual(info.gainImbalance_dB, 0.3, 'AbsTol', 0.1);
            testCase.verifyEqual(info.phaseError_deg, 1.5, 'AbsTol', 0.3);
        end

        function testLOLeakageInjection(testCase)
            % Inject DC tone 30 dB below carrier; leakage_dBc should reflect that.
            signal = fixtures.impairedIQ(1e6, 100e3, ...
                struct('Amplitude', 0.5, 'LOLeak_dBFS', 20*log10(0.5) - 30));
            info = vsa_app.rfic.loLeakage(signal);
            testCase.verifyEqual(info.leakage_dBc, -30, 'AbsTol', 2.0);
        end

        function testImageRejectionWithImbalance(testCase)
            % Without impairments → image bin essentially empty; IRR very high.
            signalClean = fixtures.impairedIQ(1e6, 100e3, struct('GainImb_dB', 0));
            infoClean = vsa_app.rfic.imageRejection(signalClean, 100e3);
            testCase.verifyGreaterThan(infoClean.irr_db, 60);

            % With 1 dB / 5° impairment, IRR drops dramatically.
            signalImp = fixtures.impairedIQ(1e6, 100e3, ...
                struct('GainImb_dB', 1.0, 'PhaseErr_deg', 5));
            infoImp = vsa_app.rfic.imageRejection(signalImp, 100e3);
            testCase.verifyLessThan(infoImp.irr_db, 30);
        end

        function testGainCompression(testCase)
            % Linear region with slope 1, then compress at high powers.
            in = (-30:2:0).';
            out = in;
            % Compress the top: subtract increasing penalty
            out(end-3:end) = out(end-3:end) - [0.3; 0.7; 1.5; 2.5];
            info = vsa_app.rfic.gainCompression(in, out);
            testCase.verifyEqual(info.slope, 1, 'AbsTol', 0.05);
            testCase.verifyTrue(isfinite(info.p1dB_in_dBFS));
        end
    end
end
