classdef StreamingTests < matlab.unittest.TestCase
%STREAMINGTESTS Verify chunked reads equal one-shot loadIQ for binary files.

    properties
        TempDir char
        Info    struct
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
        end
    end

    methods (Test)
        function testChunkedEqualsFullLoad(testCase)
            opts = struct('SampleType','int16','Endian','little', ...
                'Layout','interleavedIQ','Fs',testCase.Info.fs);
            full = vsa_app.importers.loadIQ(testCase.Info.bin, ...
                setfield(opts, 'Format','bin')); %#ok<SFLD>

            reader = vsa_app.importers.loadIQStream(testCase.Info.bin, opts);
            chunkSize = 256;
            collected = complex(zeros(0,1), zeros(0,1));
            while true
                c = reader.read(chunkSize);
                if numel(c.iq) == 0, break; end
                collected = [collected; c.iq]; %#ok<AGROW>
                if numel(c.iq) < chunkSize, break; end
            end
            reader.close();

            testCase.verifyEqual(numel(collected), numel(full.iq));
            testCase.verifyEqual(collected, full.iq, 'AbsTol', 1e-9);
        end

        function testTotalSamples(testCase)
            opts = struct('SampleType','int16','Endian','little', ...
                'Layout','interleavedIQ','Fs',testCase.Info.fs);
            reader = vsa_app.importers.loadIQStream(testCase.Info.bin, opts);
            testCase.addTeardown(@() reader.close());
            testCase.verifyEqual(reader.totalSamples(), testCase.Info.nSamples);
        end

        function testHeaderSkip(testCase)
            opts = struct('SampleType','int16','Endian','little', ...
                'Layout','interleavedIQ','HeaderBytes',64, ...
                'Fs',testCase.Info.fs);
            reader = vsa_app.importers.loadIQStream( ...
                testCase.Info.bin_header, opts);
            testCase.addTeardown(@() reader.close());
            chunk = reader.read(testCase.Info.nSamples);
            testCase.verifyEqual(numel(chunk.iq), testCase.Info.nSamples);
            testCase.verifyLessThanOrEqual(max(abs(chunk.iq)), 1.001);
        end

        function testReset(testCase)
            opts = struct('SampleType','int16','Endian','little', ...
                'Layout','interleavedIQ','Fs',testCase.Info.fs);
            reader = vsa_app.importers.loadIQStream(testCase.Info.bin, opts);
            testCase.addTeardown(@() reader.close());
            c1 = reader.read(128);
            reader.reset();
            c2 = reader.read(128);
            testCase.verifyEqual(c1.iq, c2.iq);
        end
    end
end
