# I/Q Importer Guide

Load I/Q samples from CSV, TXT, MAT, BIN/DAT, or HEX into a normalized
`IQSignal` struct.

## Basic usage

```matlab
addpath('/path/to/liraz-vite-app');   % so vsa_app.* resolves

opts = struct( ...
    'Format',      'bin', ...
    'Layout',      'interleavedIQ', ...
    'SampleType',  'int16', ...
    'Endian',      'little', ...
    'Fs',          1e6);

signal = vsa_app.importers.loadIQ('capture.bin', opts);
```

The result is a struct with `iq` (complex, normalized to `[-1, 1]`), `fs`,
`fc`, `source`, `bits`, and `meta`.

## Options

| Field           | Default          | Notes                                              |
| --------------- | ---------------- | -------------------------------------------------- |
| `Format`        | `'auto'`         | `csv` / `txt` / `mat` / `bin` / `hex` / `auto`     |
| `Layout`        | `'interleavedIQ'`| `IQ` / `QI` / `interleavedIQ` / `interleavedQI`    |
| `SampleType`    | `'int16'`        | `int8/12/14/16/24/32`, `uint*`, `float32/float64`  |
| `Endian`        | `'little'`       | `little` / `big` (binary only)                     |
| `HeaderBytes`   | `0`              | Skip N bytes at start of binary file               |
| `HeaderLines`   | `0`              | Skip N lines at start of csv/txt                   |
| `Fs`            | (required)       | Sample rate in Hz                                  |
| `Fc`            | `NaN`            | Center frequency in Hz                             |
| `Normalize`     | `true`           | Scale integer samples to `[-1, 1]`                 |
| `MatVarI/MatVarQ` | `'I'` / `'Q'` | Variable names in `.mat` files                     |
| `MatVarComplex` | `''`             | If set, load this complex variable directly        |
| `HexWidth`      | `16`             | Bits per sample for HEX                            |

## Per-format examples

### CSV (two columns of normalized floats)

```matlab
opts = struct('Format','csv', 'Layout','IQ', 'Fs',1e6);
signal = vsa_app.importers.loadIQ('capture.csv', opts);
```

If the CSV contains integer counts (max abs > 1), the importer rescales
them by the full-scale of `SampleType` (default `int16` → divide by 2^15).

### TXT with header

```matlab
opts = struct('Format','txt', 'Layout','IQ', ...
    'HeaderLines', 1, 'SampleType','int16', 'Fs',1e6);
signal = vsa_app.importers.loadIQ('capture.txt', opts);
```

### MAT with separate I and Q variables

```matlab
opts = struct('Format','mat', 'Layout','IQ', ...
    'MatVarI','I', 'MatVarQ','Q', 'Fs',1e6);
signal = vsa_app.importers.loadIQ('capture.mat', opts);
```

For a single complex variable:

```matlab
opts = struct('Format','mat', 'MatVarComplex','iq', 'Fs',1e6);
```

### Binary, interleaved IQ, int16, little-endian

```matlab
opts = struct('Format','bin', 'Layout','interleavedIQ', ...
    'SampleType','int16', 'Endian','little', 'Fs',1e6);
signal = vsa_app.importers.loadIQ('capture.bin', opts);
```

### Binary with 64-byte header to skip

```matlab
opts.HeaderBytes = 64;
```

### HEX, 16-bit signed two's complement

```matlab
opts = struct('Format','hex', 'Layout','interleavedIQ', ...
    'HexWidth',16, 'Fs',1e6);
signal = vsa_app.importers.loadIQ('capture.hex', opts);
```

## Diagnosing common problems with `previewIQ`

Always run `previewIQ` first on a new file format. It returns a debug
table of the first samples in raw, hex, and normalized form:

```matlab
T = vsa_app.importers.previewIQ('capture.bin', opts, 16);
disp(T);
```

Look for:

| Symptom                                         | Likely cause                                                                |
| ----------------------------------------------- | --------------------------------------------------------------------------- |
| `I_norm`, `Q_norm` outside `[-1, 1]`            | Wrong `SampleType` / wrong `Normalize` setting.                             |
| Raw values huge and random looking              | Endian flipped — try the other `Endian`.                                    |
| Values look fine but FFT peak at `-f0` not `+f0`| I/Q swapped — change `Layout` to `interleavedQI` (or `QI` for csv/txt/mat). |
| Persistent positive offset in `I_raw`           | Unsigned integer being treated as signed — try `uint16` and re-normalize.   |

## Verification ritual when adding a new file format

1. Generate a known CW fixture with `tests/+fixtures/generate.m`.
2. Load with `loadIQ`, check `previewIQ` shows reasonable values.
3. `fft(signal.iq)` peak lands at `round(f0/fs * N)`.
4. Run `scripts/run_tests.m` — `ImporterTests` should pass.
