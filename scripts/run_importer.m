function run_importer
%RUN_IMPORTER Manual smoke test for the I/Q importer.
%
% Generates synthetic CW fixtures, loads each format, prints a preview
% table and the FFT peak bin. Use this to eyeball that everything works
% before running the unit tests.

    here  = fileparts(mfilename('fullpath'));
    root  = fileparts(here);
    addpath(root);
    addpath(fullfile(root, 'tests'));

    outDir = fullfile(root, 'sample_data');
    info = fixtures.generate(outDir);

    fprintf('Fixtures written to %s\n', outDir);
    fprintf('  fs = %g Hz, f0 = %g Hz, N = %d, amplitude = %.2f FS\n\n', ...
        info.fs, info.f0, info.nSamples, info.amplitudeFs);

    expectedBin = round(info.f0 / info.fs * info.nSamples);

    cases = struct( ...
        'name', { 'BIN int16 LE IQ', 'BIN QI (swap)', 'CSV', 'TXT', 'MAT', 'HEX' }, ...
        'file', { info.bin, info.bin_qi, info.csv, info.txt, info.mat, info.hex }, ...
        'opts', { ...
            struct('Format','bin','Layout','interleavedIQ','SampleType','int16','Endian','little','Fs',info.fs), ...
            struct('Format','bin','Layout','interleavedIQ','SampleType','int16','Endian','little','Fs',info.fs), ...
            struct('Format','csv','Layout','IQ','Fs',info.fs), ...
            struct('Format','txt','Layout','IQ','HeaderLines',1,'SampleType','int16','Fs',info.fs), ...
            struct('Format','mat','Layout','IQ','MatVarI','I','MatVarQ','Q','Fs',info.fs), ...
            struct('Format','hex','Layout','interleavedIQ','HexWidth',16,'Fs',info.fs)});

    for k = 1:numel(cases)
        c = cases(k);
        fprintf('--- %s -------------------------------------\n', c.name);
        signal = vsa_app.importers.loadIQ(c.file, c.opts);
        X = fft(signal.iq);
        [~, peak] = max(abs(X));
        fprintf('  N = %d, fs = %g, max|iq| = %.3f, peak bin = %d (expected %d)\n', ...
            numel(signal.iq), signal.fs, max(abs(signal.iq)), peak - 1, expectedBin);
        fprintf('  Preview (first 4 samples):\n');
        T = vsa_app.importers.previewIQ(c.file, c.opts, 4);
        disp(T);
    end
end
