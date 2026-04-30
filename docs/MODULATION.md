# Modulation Guide

The `+modulation` package handles digital modulation EVM/MER measurements
for the schemes most commonly seen in AD9361 work.

## Supported schemes

| Scheme | Constellation | Notes                                |
| ------ | ------------- | ------------------------------------ |
| BPSK   | 2-pt          | Used for sync/preambles              |
| QPSK   | 4-pt          | Default for many SDR demos           |
| 8PSK   | 8-pt          | EDGE / DVB                           |
| 16QAM  | 16-pt square  | Mid-density data                     |
| 64QAM  | 64-pt square  | Wi-Fi / LTE downlink                 |
| 256QAM | 256-pt square | LTE / Wi-Fi / DOCSIS                 |

All reference constellations are normalized to **unit average power**
(`mean(\|pts\|²) = 1`) — so EVM calculations don't depend on amplitude.

## v1 limitations

- **No matched filter / pulse shaping.** The demod assumes you've already
  produced symbol-rate samples (1 sample per symbol). If `Sps > 1`, the
  demod picks the center sample of each `Sps` block; it does **not**
  apply RRC matched filtering or timing recovery.
- **No equalizer.** Multipath / amplitude tilt will produce inflated EVM.

These are intentional v1 limitations. Real receivers do all of the above
— adding them is a future iteration.

## Iterative carrier lock

Carrier lock is **iterative**: the demod no longer settles for a single
M-th-power FFT estimate. Instead it loops `fineCFO → derotate → re-estimate`
until the residual converges. Each pass uses a 4th- (or 8th-, for 8PSK)
power FFT followed by **parabolic peak interpolation** on the three bins
around the peak — giving sub-bin Hz precision instead of `Fs/(N·M)` Hz
quantization.

```text
y0 = received samples
for iter = 1..MaxLockIters
    df         = fineCFO(y, fs, M)            % parabolic-refined Hz
    if sign(df) flipped  step *= 0.5          % oscillation guard
    y          = derotate(y, fs, df * step)
    cfoTotal  += df * step
    evm        = EVM_RMS(y_normalized)
    if |df| < CfoToleranceHz                  -> converged
    if EVM stalls EvmDeltaTol for 3 iters     -> converged
end
```

### Options

| Option              | Default                          | Purpose                          |
| ------------------- | -------------------------------- | -------------------------------- |
| `MaxLockIters`      | 50                               | Hard cap on iterations           |
| `CfoToleranceHz`    | `max(1e-3, fs/N · 1e-3)`         | Residual delta below this exits  |
| `EvmToleranceDelta` | `1e-4` (linear EVM)              | Stall detection threshold        |

### New result fields

| Field             | Meaning                                                 |
| ----------------- | ------------------------------------------------------- |
| `cfo_hz`          | Total CFO removed by the lock loop (Hz)                 |
| `cfo_residual_hz` | Last residual delta seen — proxy for remaining offset   |
| `lock_iterations` | How many iterations the loop ran                        |
| `lock_converged`  | `true` if any convergence criterion fired               |
| `evm_history`     | Per-iteration EVM_RMS (linear), useful for debugging    |

The loop is tolerant: if a signal is noise-only it exits at `MaxLockIters`
with `lock_converged = false` rather than throwing. Existing callers that
read only `cfo_hz` keep working — the new fields are additive.

## Usage

```matlab
result = vsa_app.modulation.demod(signal, 'QPSK', struct('Sps', 1, 'CorrectCFO', true));
% result.symbols, result.decisions, result.reference
% result.evm_rms_pct, result.evm_peak_pct, result.mer_db, result.cfo_hz
```

## EVM expectation vs SNR

For AWGN-only channels, ideal EVM follows:

```
EVM_RMS ≈ 10^(-SNR_dB / 20)
```

| SNR (dB) | Expected EVM (RMS) |
| -------- | ------------------ |
| 10       | ~31.6 %            |
| 15       | ~17.8 %            |
| 20       | ~10.0 %            |
| 25       | ~5.6 %             |
| 30       | ~3.16 %            |
| 35       | ~1.78 %            |
| 40       | ~1.0 %             |

The unit tests in `tests/ModulationTests.m` verify these tolerances for
QPSK at 20 dB and 16-/64-QAM at 30/35 dB.

## EVM vs MER

```
MER_dB = -20 · log10(EVM_RMS)
```

So a 10% EVM = 20 dB MER, 1% = 40 dB. They are the same thing in different
units. Vendors disagree about which to report; we return both.

## Reference constellations

Direct access (e.g. for plotting):

```matlab
pts = vsa_app.modulation.referenceConstellation('64QAM');
scatter(real(pts), imag(pts));
```
