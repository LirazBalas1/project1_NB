# Project Constraints

These rules are intentional limits on what this project will and won't do.
They exist so that future contributors (human or AI) don't accidentally
turn the codebase into a half-baked imitation of a commercial tool.

## 1. Not a Keysight clone

This is a **generic, professional I/Q analyzer** inspired by Keysight VSA
workflows — it is **not** an attempt to clone the 89600 VSA. In particular,
the project will **not** include standard-specific demodulators:

- 5G NR (FR1 / FR2)
- LTE
- 802.11 / WLAN
- Bluetooth / BLE
- Radar pulse analysis

Reason: each of those standards is hundreds of pages of spec; doing them
correctly is a project of its own. Generic QAM/PSK demod is honest. A
half-implemented "5G demod" would be misleading.

If a standard demodulator is needed later, it goes in a separate package
(`+vsa_app/+standards/...`) with its own test fixtures and reference
documents — never as a fake stub here.

## 2. No placeholder measurements

Every public function that returns a number must compute that number from
physical math, and at least one unit test must verify it against a synthetic
fixture with known ground truth.

Anti-patterns explicitly banned:
- Returning hardcoded constants because "it usually looks about right"
- Returning the input unchanged labeled as a measurement
- Function bodies of `info.foo = NaN; %% TODO`
- Catching unimplemented branches and silently returning zeros

If a measurement is genuinely unimplementable in the current iteration, the
function does not exist yet. Add it later when honest.

## 3. Streaming for high-rate captures

Standard tier (2.16 GSPS) and Advanced tier files do not fit in RAM. Any
new pipeline that consumes IQ must support `IQStreamReader`-style chunked
reads. `loadIQ` (one-shot, full-file) is for files that fit; the streaming
path is for everything else.

## 4. dBm requires explicit calibration

`dBm` and `dBm/Hz` units require:

- `RefImpedance` (Ω) — the load impedance you assume.
- `RefFullScaleDBM` — the dBm value that corresponds to `0 dBFS` after
  whatever calibration step put the data into normalized full-scale form.

Without an explicit `RefFullScaleDBM`, the code derives it from impedance
assuming a full-scale sine: `RefFullScaleDBM = 10·log10(500/Z)`. This is
documented inline in `+vsa_app/+dsp/private/psdScaling.m`. **If you don't
know the calibration, use `dBFS` and `dBFS/Hz`** — those have no hidden
assumptions.

## 5. RBW comes from ENBW, not Fs/NFFT alone

Every spectrum/PSD output exposes `enbw_bins` and `enbw_hz`. Channel
power, OBW, ACPR, and any future broadband measurement consume `enbw_hz`
to correct for the noise gain of the chosen window. The naïve `Fs/NFFT`
form is wrong by 1.5–4 dB depending on window — never use it bare.

## 6. Importers always offer a preview

`vsa_app.importers.previewIQ` is the canonical debugging tool. Any new
file format added must have a corresponding fixture and a preview path.
Users should be able to inspect raw / hex / normalized values **before**
running any DSP — this is how you catch I/Q swap, endian flips, and
sample-width mistakes.

## 7. Acceptance criteria for "done"

A task is only complete when:

1. All `runtests('tests')` pass.
2. The smoke demo (`scripts/run_demo.m`) runs end-to-end with no errors,
   exercising importer → DSP → measurements → modulation → RFIC.
3. The GUI (`vsa_app.gui.VSAApp`) loads a fixture file and produces
   correct values on every tab.
4. Every supported file format has at least one example in
   `docs/IMPORT_GUIDE.md`.
5. No placeholder measurements (see rule 2).
