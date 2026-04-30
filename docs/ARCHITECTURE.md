# VSA Architecture

A Vector Signal Analyzer for AD9361 work, organized into nine independent
modules ("agents"). Each owns one concern, exposes a small public API, and
talks to the others only through a shared data contract: the `IQSignal`
struct (and, for measurements, the `spec` struct).

## Data contract: `IQSignal`

Created by `vsa_app.util.IQSignal(iq, fs, ...)`.

| Field    | Type                | Notes                                                       |
| -------- | ------------------- | ----------------------------------------------------------- |
| `iq`     | complex column vec  | Normalized to `[-1, 1]` full-scale                          |
| `fs`     | positive scalar     | Sample rate in Hz                                           |
| `fc`     | scalar              | Center frequency in Hz; `NaN` for baseband                  |
| `source` | char                | File path or `'synthetic'`                                  |
| `bits`   | scalar              | Original sample width (8/12/14/16/24/32) or `NaN` for float |
| `meta`   | struct              | Format-specific provenance                                  |

## Data contract: `spec`

Produced by `vsa_app.dsp.spectrum` / `vsa_app.dsp.computePSD`.

| Field        | Notes                                              |
| ------------ | -------------------------------------------------- |
| `f`          | frequency vector [Hz] (centered around 0 by default) |
| `P`          | power vector in `units`                            |
| `units`      | `'dBFS' \| 'dBFS/Hz' \| 'dBm' \| 'dBm/Hz' \| 'lin_PS' \| 'lin_PSD'` |
| `nfft`       | FFT length used                                    |
| `window`     | window name                                        |
| `enbw_bins`  | window's ENBW in bins                              |
| `enbw_hz`    | ENBW in Hz (for measurement RBW correction)        |
| `rbw_hz`     | alias of `enbw_hz`                                 |
| `fs`, `fc`   | passthrough                                        |

Measurements always consume `spec` rather than re-FFT'ing the IQ.

## Module layout

```
+vsa_app/
  +importers/     loadIQ, loadIQStream, previewIQ, detectFormat (CSV/TXT/MAT/BIN/HEX)
  +dsp/           spectrum, computePSD (Welch), spectrogram, window factory,
                  parabolicPeak, czt (Bluestein), adaptiveSpectrum (zoom loop)
  +measurements/  peakSearch, channelPower, obw, acpr, sfdr, thd
  +modulation/    demod (BPSK/QPSK/8PSK/16/64/256-QAM), evm, referenceConstellation
  +rfic/          dcOffset, loLeakage, iqImbalance, imageRejection, gainCompression
  +gui/           VSAApp (programmatic uifigure)
  +util/          IQSignal, Tier, units
tests/            DSPTests, MeasurementsTests, ModulationTests, RFICTests,
                  StreamingTests, TierTests, ImporterTests, +fixtures/
scripts/          run_importer, run_tests, run_demo
docs/             ARCHITECTURE, IMPORT_GUIDE, UNITS, MEASUREMENTS, MODULATION,
                  AD9361_NOTES, TIERS, CONSTRAINTS
```

## The nine agents

1. **Architecture** — `IQSignal` + `spec` contracts; this document.
2. **Importers** — `loadIQ` (one-shot), `loadIQStream` (chunked), `previewIQ`.
3. **DSP/Spectrum** — windowed FFT (`spectrum`), Welch PSD (`computePSD`),
   STFT (`spectrogram`); window factory with proper CG/NG/ENBW. For
   sub-bin peak frequency, `adaptiveSpectrum` runs an iterative refinement:
   `spectrum → parabolicPeak → czt zoom loop → peakFreqHz`. The zoom span
   halves each pass until `|Δfpeak| < FreqToleranceHz`. CZT NFFT_zoom may
   exceed the active Tier cap — `Tier.check` warns but never blocks.
4. **Measurements** — peakSearch, channelPower, obw, acpr, sfdr, thd —
   all built on `spec`, all ENBW-corrected.
5. **Modulation** — generic QAM/PSK demod + EVM/MER/CFO with an iterative
   carrier-lock loop (`fineCFO → derotate → re-estimate` until residual,
   EVM stall, or `MaxLockIters` exit). No standard-specific demods (per
   `CONSTRAINTS.md`). See `MODULATION.md` for details.
6. **RFIC** — AD9361-specific impairment measurements: DC offset, LO
   leakage, IQ gain/phase imbalance, image rejection, gain compression.
7. **GUI** — `VSAApp` programmatic uifigure with five tabs.
8. **Tests** — `matlab.unittest` per agent, with synthetic fixtures
   (CW, two-tone, QPSK/QAM, impaired tone) — every measurement has
   ground truth.
9. **Documentation** — `docs/`, including unit conventions and project
   constraints.

## Why this split

Each agent can be implemented (or extended) in a separate Codex/Claude
task without stepping on the others. The contracts are stable; the modules
are independently buildable and testable.

## Pipeline

```
file → loadIQ → IQSignal
                 ↓
           +dsp.spectrum / computePSD → spec
                 ↓
       +measurements (peak, channel, OBW, ACPR, SFDR, THD)
                 ↓
                                  IQSignal → +modulation.demod
                                  IQSignal → +rfic.* (calibration captures)
```

## Project constraints

See `CONSTRAINTS.md` — short version: not a Keysight clone, no placeholder
measurements, streaming for high-rate, dBm only with calibration.
