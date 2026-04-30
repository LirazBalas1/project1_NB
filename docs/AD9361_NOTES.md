# AD9361-specific Notes

The `+rfic` package is tuned for the impairments and operating envelope of
the **Analog Devices AD9361** (and very similar parts like AD9364, AD9363).

## Operating envelope

| Spec                        | Value                              |
| --------------------------- | ---------------------------------- |
| Sample rate (per channel)   | 520 kSPS – 61.44 MSPS, complex IQ  |
| Analog baseband BW          | ~200 kHz – 56 MHz (programmable)   |
| ADC / DAC resolution        | 12-bit signed two's complement     |
| LO range                    | 70 MHz – 6 GHz                     |
| Typical IRR (uncalibrated)  | 25–40 dB                           |
| Typical IRR (calibrated)    | 60–80 dB                           |
| Typical LO leakage          | -25 to -50 dBc (uncalibrated)      |

These numbers tell you what the `+rfic` measurements should produce on
real captures. If your measurement says `IRR = 100 dB`, something is
suspicious (probably a synthetic fixture or a DC tone artifact).

## Impairment definitions

### LO leakage (DC leakage)

When the LO bleeds into the baseband path, you get a DC tone. Measured by
`vsa_app.rfic.loLeakage`:

```
leakage_dBc = power_at_DC_dBFS - strongest_other_tone_dBFS
```

For a single-tone calibration capture, this is the textbook value. For a
modulated capture, the "other tone" might just be modulation centered
around DC — interpret with care.

### IQ gain / phase imbalance

The transmit and receive paths have nominally equal I and Q channels;
real hardware has a few tenths of a dB of gain mismatch and a few degrees
of phase mismatch. Measured by `vsa_app.rfic.iqImbalance` from a single
positive-frequency tone:

- `gainImbalance_dB = 20·log10(b/a)` where `a, b` are I and Q amplitudes.
- `phaseError_deg` = how far the I/Q relative phase deviates from 90°.

Predicted IRR from these:

```
IRR_dB = 10·log10((1 + 2g·cos(ε) + g²) / (1 - 2g·cos(ε) + g²))
```

where `g = b/a` and `ε` is the phase error in radians. Implemented in
`iqImbalance` so you can compare the predicted and the measured (image-
bin-based) IRR — they should match within a fraction of a dB.

### DC offset

Mean of I and Q over the capture. Measured by `vsa_app.rfic.dcOffset`.
Quoted in dBFS so it's comparable to LO leakage.

### Image rejection (IRR)

Direct measurement: power at `+f_tone` vs power at `-f_tone`. Use
`vsa_app.rfic.imageRejection` with a single-tone fixture.

### Gain compression (1 dB)

`vsa_app.rfic.gainCompression(input_dBFS, output_dBFS)` fits the linear
region (lowest 1/3 of input powers) and reports the input level at which
output drops 1 dB below the line.

## Suggested calibration capture

To exercise all five RFIC measurements in one go:

1. Generate a single tone at fixed frequency (say, 1 MHz at fs = 30.72 MSPS).
2. Apply known DC offset (e.g. `0.05` on I).
3. Apply known gain imbalance (e.g. `0.3 dB` on Q).
4. Apply known phase imbalance (e.g. `1.5°`).
5. Save as int16 binary IQ.

The fixture `tests/+fixtures/impairedIQ.m` does exactly this. The unit
tests in `tests/RFICTests.m` verify recovery within 0.1 dB / 0.3°.

## Bandwidth tier classification

AD9361's 61.44 MSPS native rate puts it well inside Keysight's
**Essentials** (160 MHz BW). For higher tiers, the captured file would
need to come from a different RFIC (AD9371 / ADRV9009 for Essentials,
RFSoC ZCU111 for Standard).

The `+util/Tier.m` class warns if a loaded signal exceeds a tier's
envelope; AD9361 captures will never trigger Essentials warnings.
