function info = generate(outDir)
%GENERATE Build synthetic CW fixtures in CSV/TXT/MAT/BIN/HEX formats.
%
% info = generate(outDir)
%
% outDir defaults to 'sample_data' relative to the project root. Returns a
% struct with the absolute paths and the ground-truth parameters used:
%   info.fs, info.f0, info.amplitudeFs, info.bits, info.nSamples
%   info.csv, info.txt, info.mat, info.bin, info.bin_be, info.bin_qi,
%   info.bin_header, info.hex
%
% A pure CW at f0 means: x(n) = A * exp(j*2*pi*f0*n/fs).
% After FFT with N samples, the peak should land at bin = round(f0/fs * N).

    if nargin < 1 || isempty(outDir)
        thisDir  = fileparts(mfilename('fullpath'));
        rootDir  = fileparts(fileparts(thisDir));
        outDir   = fullfile(rootDir, 'sample_data');
    end
    if ~exist(outDir, 'dir')
        mkdir(outDir);
    end

    info.fs          = 1e6;
    info.f0          = 100e3;
    info.nSamples    = 4096;
    info.bits        = 16;
    info.amplitudeFs = 0.7;          % normalized fraction of full-scale
    fullScale        = 2^(info.bits - 1);
    countsAmplitude  = round(info.amplitudeFs * fullScale);

    n  = (0:info.nSamples - 1).';
    phase = 2 * pi * info.f0 / info.fs * n;
    I_norm = info.amplitudeFs * cos(phase);
    Q_norm = info.amplitudeFs * sin(phase);
    I_int  = round(countsAmplitude * cos(phase));
    Q_int  = round(countsAmplitude * sin(phase));

    % --- CSV : two columns of normalized floats ------------------------------
    info.csv = fullfile(outDir, 'cw_100k.csv');
    writematrix([I_norm, Q_norm], info.csv);

    % --- TXT : two columns, header line, integer values --------------------
    info.txt = fullfile(outDir, 'cw_100k.txt');
    fid = fopen(info.txt, 'w');
    fprintf(fid, '# CW 100kHz, fs=1MHz, int16 counts\n');
    for k = 1:numel(I_int)
        fprintf(fid, '%d\t%d\n', I_int(k), Q_int(k));
    end
    fclose(fid);

    % --- MAT : I and Q as separate vectors --------------------------------
    info.mat = fullfile(outDir, 'cw_100k.mat'); %#ok<NASGU>
    I = I_norm; Q = Q_norm; %#ok<NASGU>
    save(fullfile(outDir, 'cw_100k.mat'), 'I', 'Q', '-v7');
    info.mat = fullfile(outDir, 'cw_100k.mat');

    % --- BIN : interleaved IQ, int16, little endian -----------------------
    info.bin = fullfile(outDir, 'cw_100k_int16_le_iq.bin');
    writeInterleavedInt16(info.bin, I_int, Q_int, 'ieee-le', 0);

    % --- BIN : same data but big endian (for endian-mismatch test) --------
    info.bin_be = fullfile(outDir, 'cw_100k_int16_be_iq.bin');
    writeInterleavedInt16(info.bin_be, I_int, Q_int, 'ieee-be', 0);

    % --- BIN : interleaved QI (for I/Q swap test) -------------------------
    info.bin_qi = fullfile(outDir, 'cw_100k_int16_le_qi.bin');
    writeInterleavedInt16(info.bin_qi, Q_int, I_int, 'ieee-le', 0);

    % --- BIN : with 64-byte header --------------------------------------
    info.bin_header = fullfile(outDir, 'cw_100k_int16_le_iq_hdr.bin');
    writeInterleavedInt16(info.bin_header, I_int, Q_int, 'ieee-le', 64);

    % --- HEX : packed 16-bit signed two's complement --------------------
    info.hex = fullfile(outDir, 'cw_100k_int16.hex');
    writeHex(info.hex, I_int, Q_int, info.bits);
end

function writeInterleavedInt16(filename, A, B, machineFmt, headerBytes)
    fid = fopen(filename, 'w', machineFmt);
    if fid < 0
        error('generate:openFailed', 'Cannot open %s for write.', filename);
    end
    cleanup = onCleanup(@() fclose(fid));
    if headerBytes > 0
        fwrite(fid, zeros(headerBytes, 1, 'uint8'), 'uint8');
    end
    interleaved = zeros(2 * numel(A), 1, 'int16');
    interleaved(1:2:end) = int16(A);
    interleaved(2:2:end) = int16(B);
    fwrite(fid, interleaved, 'int16');
end

function writeHex(filename, I, Q, bits)
    fullScale = 2^bits;
    nibbles   = bits / 4;
    fid = fopen(filename, 'w');
    if fid < 0
        error('generate:openFailed', 'Cannot open %s for write.', filename);
    end
    cleanup = onCleanup(@() fclose(fid));
    for k = 1:numel(I)
        v = I(k);
        if v < 0, v = v + fullScale; end
        fprintf(fid, '%s ', upper(dec2hex(v, nibbles)));
        v = Q(k);
        if v < 0, v = v + fullScale; end
        fprintf(fid, '%s\n', upper(dec2hex(v, nibbles)));
    end
end
