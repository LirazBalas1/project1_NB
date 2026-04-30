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
- **Coarse CFO only.** 4th-power CFO estimate (8th-power for 8PSK)
  followed by derotation. No phase-locked tracking loop.

These are intentional v1 limitations. Real receivers do all of the above
— adding them is a future iteration.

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
