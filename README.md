# liraz-vsa (in `liraz-vite-app` repo)

A MATLAB-based Vector Signal Analyzer for AD9361 RFIC work, organized as
nine independent modules / "agents". Inspired by Keysight VSA workflows
but **not** a Keysight clone — see `docs/CONSTRAINTS.md` for what's in and
out of scope.

> **Note on the repo name**: this repo is `liraz-vite-app`. The Vite
> name is misleading — the project is MATLAB. Plan is to rename later.

## Status

| Module                | State                                                       |
| --------------------- | ----------------------------------------------------------- |
| Architecture contract | `IQSignal` + `spec` defined                                 |
| Importers             | CSV/TXT/MAT/BIN/HEX one-shot + binary streaming reader      |
| DSP / Spectrum        | Windows (Hann/Hamming/Blackman/Flat-top/Kaiser/Rect), Welch PSD, single-shot spectrum, STFT |
| Measurements          | peakSearch, channelPower, obw, acpr, sfdr, thd              |
| Modulation / EVM      | BPSK/QPSK/8PSK/16/64/256-QAM demod with coarse CFO recovery |
| RFIC (AD9361)         | dcOffset, loLeakage, iqImbalance, imageRejection, gainCompression |
| GUI                   | Programmatic uifigure with 5 tabs                           |
| Tier system           | Essentials / Standard / Advanced advisory caps              |
| Tests                 | ~40 unit tests across all modules, ground-truth synthetic fixtures |
| Documentation         | Architecture, units, measurements, modulation, AD9361, tiers, constraints |

## Quick start

```matlab
addpath('/path/to/liraz-vite-app');

% Load
opts = struct('Format','bin', 'Layout','interleavedIQ', ...
    'SampleType','int16', 'Endian','little', 'Fs',1e6);
signal = vsa_app.importers.loadIQ('capture.bin', opts);

% Always preview first to catch I/Q swap, endian, sample-width mistakes
T = vsa_app.importers.previewIQ('capture.bin', opts, 16);
disp(T);

% Spectrum + peak
spec  = vsa_app.dsp.spectrum(signal, struct('NFFT', 16384, 'Window', 'hann'));
peaks = vsa_app.measurements.peakSearch(spec, struct('N', 5));
disp(peaks);

% AD9361 calibration measurements
dc  = vsa_app.rfic.dcOffset(signal);
iqi = vsa_app.rfic.iqImbalance(signal, 100e3);
lol = vsa_app.rfic.loLeakage(signal);
```

Open the GUI:

```matlab
app = vsa_app.gui.VSAApp();
```

## Run tests

From the project root:

```matlab
runtests('tests', 'IncludeSubfolders', false)
```

or via the helper:

```matlab
run('scripts/run_tests.m');
```

End-to-end smoke demo across every agent:

```matlab
run('scripts/run_demo.m');
```

## Layout

```
+vsa_app/
  +importers/  +dsp/  +measurements/  +modulation/  +rfic/  +gui/  +util/
tests/
scripts/   run_importer.m, run_tests.m, run_demo.m
docs/      ARCHITECTURE, IMPORT_GUIDE, UNITS, MEASUREMENTS, MODULATION,
           AD9361_NOTES, TIERS, CONSTRAINTS
sample_data/   (gitignored — regenerate via tests/+fixtures/generate.m)
```

## Tier targets (advisory)

| Tier        | Max BW     | Max NFFT  | Notes                                  |
| ----------- | ---------- | --------- | -------------------------------------- |
| Essentials  | 160 MHz    | 65,536    | AD9361 fits comfortably                |
| Standard    | 2.16 GHz   | 131,072   | Requires streaming reader              |
| Advanced    | unlimited  | 409,601   | Arbitrary NFFT (mixed-radix `fft`)     |

`vsa_app.util.Tier.check(tier, signal, nfft)` warns if a setup exceeds
the named tier — see `docs/TIERS.md`.

## Project constraints

This project is intentionally **not** a Keysight 89600 VSA clone. No
5G NR / LTE / WLAN / Bluetooth / radar standard demodulators. Generic
QAM/PSK only. **No placeholder measurements** — every number is computed
from physical math and validated by a synthetic ground-truth test. See
`docs/CONSTRAINTS.md`.
