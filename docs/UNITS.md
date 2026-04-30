# Units in liraz-vsa

The DSP and measurement modules speak six unit systems. Pick the right one
for the job and the meaning is unambiguous; pick the wrong one and you'll
be off by 1.5–30 dB depending on what's wrong.

## The six units

| Unit       | What it measures                          | When to use                         |
| ---------- | ----------------------------------------- | ----------------------------------- |
| `lin_PS`   | Linear power per bin (V²)                 | Internal math                       |
| `lin_PSD`  | Linear power per Hz (V²/Hz)               | Internal math, broadband signals    |
| `dBFS`     | dB relative to full-scale (`max\|iq\|=1`) | Default — no assumptions            |
| `dBFS/Hz`  | PSD in dBFS / Hz                          | Noise floors, broadband             |
| `dBm`      | dB referenced to 1 mW                     | RF measurements with calibration    |
| `dBm/Hz`   | PSD in dBm / Hz                           | Phase noise, sensitivity            |

## When in doubt: use dBFS

`dBFS` makes no hidden assumptions. It's just `20·log10(amplitude / 1)`
where 1 is the full-scale amplitude after the importer normalized the
samples. For comparisons within a single capture, `dBFS` is the cleanest
unit.

## dBm: explicit calibration only

The conversion `dBFS → dBm` requires you to declare:

- **`RefImpedance`** (Ω): the load impedance the signal is referenced to.
  Default 50 Ω.
- **`RefFullScaleDBM`** (dBm): what `0 dBFS` actually is in dBm.

If you don't supply `RefFullScaleDBM`, the code derives it under one
specific assumption: that 0 dBFS represents a sine wave swinging to peak
voltage 1 V into `RefImpedance`. Then mean power is `0.5 V² / Z`, and:

```
RefFullScaleDBM = 10 · log10(0.5 V² / Z / 1 mW) = 10 · log10(500 / Z)
                = 10 dBm  (for Z = 50 Ω)
```

For 50 Ω, this means `0 dBFS = +10 dBm`. **If your hardware calibration
is different, you must pass `RefFullScaleDBM` explicitly.** Otherwise stay
in dBFS.

This rule is enforced in `+vsa_app/+dsp/private/psdScaling.m`.

## RBW comes from ENBW

For any window other than rectangular, the effective resolution bandwidth
is wider than `Fs/NFFT`. The relationship is:

```
RBW_Hz = ENBW_bins(window) · Fs / NFFT
```

Typical ENBW values:

| Window   | ENBW (bins) |
| -------- | ----------- |
| Rect     | 1.00        |
| Hann     | 1.50        |
| Hamming  | 1.36        |
| Blackman | 1.73        |
| Flat-top | ≈ 3.77      |
| Kaiser β=8.6 | ≈ 1.85  |

`spectrum()` / `computePSD()` always emit `spec.enbw_bins` and
`spec.enbw_hz`. Use them.

## Quick conversions

`vsa_app.util.units(value, fromUnits, toUnits, ...)` converts between any
of the six units. For PS↔PSD conversions you must supply `'RBW', rbw_hz`.

```matlab
% -10 dBFS into a 1 kHz bin → -40 dBFS/Hz
psd = vsa_app.util.units(-10, 'dBFS', 'dBFS/Hz', 'RBW', 1000);

% Same -10 dBFS to dBm at default 50 Ω → 0 dBm
dbm = vsa_app.util.units(-10, 'dBFS', 'dBm');
```

## Common mistakes

| Symptom                                         | Likely cause                                    |
| ----------------------------------------------- | ----------------------------------------------- |
| Channel power looks ~1.7 dB too high            | Forgot ENBW correction (used Hann without it)   |
| Switching window changes "channel power"        | Same — measurement function is summing bin power without ENBW correction |
| dBm reading is off by exactly 10 dB             | Default `RefFullScaleDBM = 10` for 50 Ω; recalibrate |
| Phase noise PSD has slope -10 dB/decade weirdly | Reading PS as PSD or vice versa                 |
