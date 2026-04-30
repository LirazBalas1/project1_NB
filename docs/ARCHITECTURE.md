# VSA Architecture

A Vector Signal Analyzer for AD9361 work, organized into nine independent
modules ("agents"). Each owns one concern, exposes a small public API, and
talks to the others only through a shared data contract: the `IQSignal`
struct.

## Data contract: `IQSignal`

Created by `vsa_app.util.IQSignal(iq, fs, ...)`.

| Field    | Type                | Notes                                                      |
| -------- | ------------------- | ---------------------------------------------------------- |
| `iq`     | complex column vec  | Normalized to `[-1, 1]` full-scale                         |
| `fs`     | positive scalar     | Sample rate in Hz                                          |
| `fc`     | scalar              | Center frequency in Hz; `NaN` for baseband                 |
| `source` | char                | File path or `'synthetic'`                                 |
| `bits`   | scalar              | Original sample width (8/12/14/16/24/32) or `NaN` for float |
| `meta`   | struct              | Format-specific provenance (header info, scaling, etc.)    |

All downstream agents consume `IQSignal` and never touch the raw file
themselves.

## Module layout

```
+vsa_app/
  +importers/      I/Q file loading             (THIS ITERATION)
  +dsp/            FFT, PSD, spectrogram        (api stubs)
  +measurements/   Markers, channel power, OBW  (api stubs)
  +modulation/     EVM/MER for QAM/PSK          (api stubs)
  +rfic/           AD9361-specific measurements (api stubs)
  +gui/            App Designer UI              (api stubs)
  +util/           Shared helpers (IQSignal)
tests/             matlab.unittest classes
scripts/           CLI entry points
docs/              Module guides
sample_data/       Generated fixtures
```

## The nine agents

1. **Architecture** — owns this document and the `IQSignal` contract.
2. **Importers** — `loadIQ`, `previewIQ`, `detectFormat`. Implemented now.
3. **DSP/Spectrum** — `computePSD`, `spectrum`, `spectrogram`.
4. **Measurements** — `peakSearch`, `channelPower`, `obw`, `acpr`, `sfdr`, `thd`.
5. **Modulation** — `demod(signal, scheme, opts)` returning EVM/MER/CFO.
6. **RFIC** — `loLeakage`, `iqImbalance`, `dcOffset`, `imageRejection`,
   `gainCompression`. AD9361-aware.
7. **GUI** — `VSAApp.mlapp`. Calls into the modules; no DSP code of its own.
8. **Tests** — `matlab.unittest` classes plus the synthetic-fixture generator
   in `tests/+fixtures/generate.m`.
9. **Documentation** — `docs/ARCHITECTURE.md` (this file), `docs/IMPORT_GUIDE.md`,
   plus future `UNITS.md`, `MEASUREMENTS.md`, `AD9361_NOTES.md`.

## Why this split

Each agent can be implemented in a separate Codex Cloud task without
stepping on the others. The contract is the `IQSignal` struct plus the
result types each agent emits — keep those stable and the modules are
independently buildable.
