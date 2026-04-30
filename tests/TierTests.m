classdef TierTests < matlab.unittest.TestCase

    methods (TestClassSetup)
        function setupPath(testCase)
            here = fileparts(mfilename('fullpath'));
            projectRoot = fileparts(here);
            origPath = addpath(projectRoot, here);
            testCase.addTeardown(@() path(origPath));
        end
    end

    methods (Test)

        function testTierByName(testCase)
            t = vsa_app.util.Tier.byName('Standard');
            testCase.verifyEqual(t.maxBW, 2.16e9);
            testCase.verifyEqual(t.maxNFFT, 131072);
        end

        function testEssentialsAcceptsAD9361(testCase)
            % AD9361 max fs = 61.44 MSPS → comfortably inside Essentials.
            sig = vsa_app.util.IQSignal(complex(zeros(64,1), zeros(64,1)), 61.44e6);
            ok = vsa_app.util.Tier.check('Essentials', sig, 4096);
            testCase.verifyTrue(ok);
        end

        function testEssentialsRejectsLargeBW(testCase)
            sig = vsa_app.util.IQSignal(complex(zeros(64,1), zeros(64,1)), 200e6);
            testCase.verifyWarning( ...
                @() vsa_app.util.Tier.check('Essentials', sig, 4096), ...
                'Tier:bandwidthExceeded');
        end

        function testStandardAcceptsLargeBW(testCase)
            sig = vsa_app.util.IQSignal(complex(zeros(64,1), zeros(64,1)), 1e9);
            ok = vsa_app.util.Tier.check('Standard', sig, 4096);
            testCase.verifyTrue(ok);
        end

        function testAdvancedAccepts409601NFFT(testCase)
            sig = vsa_app.util.IQSignal(complex(zeros(64,1), zeros(64,1)), 100e6);
            ok = vsa_app.util.Tier.check('Advanced', sig, 409601);
            testCase.verifyTrue(ok);
        end

        function testStandardRejects409601NFFT(testCase)
            sig = vsa_app.util.IQSignal(complex(zeros(64,1), zeros(64,1)), 100e6);
            testCase.verifyWarning( ...
                @() vsa_app.util.Tier.check('Standard', sig, 409601), ...
                'Tier:nfftExceeded');
        end

        function testResolutionFormula(testCase)
            sig = vsa_app.util.IQSignal(complex(zeros(64,1), zeros(64,1)), 1e6);
            rbw = vsa_app.util.Tier.resolution(sig, 1024, 'hann');
            testCase.verifyEqual(rbw, 1.5 * 1e6 / 1024, 'AbsTol', 0.01 * 1e6/1024);
        end

        function testUnitsConversion_FsToPSD(testCase)
            % -10 dBFS at RBW=1000 Hz → -10 - 30 = -40 dBFS/Hz (since 10log10(1000)=30)
            psd = vsa_app.util.units(-10, 'dBFS', 'dBFS/Hz', 'RBW', 1000);
            testCase.verifyEqual(psd, -40, 'AbsTol', 1e-9);
        end

        function testUnitsConversion_FsToDBM(testCase)
            % Default impedance 50 Ω → 0 dBFS = 10*log10(500/50) = 10 dBm.
            dbm = vsa_app.util.units(0, 'dBFS', 'dBm');
            testCase.verifyEqual(dbm, 10, 'AbsTol', 1e-9);
        end
    end
end
