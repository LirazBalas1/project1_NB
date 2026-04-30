# Measurements Guide

All measurement functions consume a `spec` struct produced by
`vsa_app.dsp.spectrum` or `vsa_app.dsp.computePSD`. The spec carries
`enbw_bins`, `enbw_hz`, `rbw_hz`, and units, so measurements can correct
for window noise gain automatically.

## peakSearch

```matlab
peaks = vsa_app.measurements.peakSearch(spec, opts);
% opts.N (default 5)
% opts.MinSeparationHz (default rbw_hz * 5)
% opts.ThresholdDB (default 6 dB above noise floor)
```

Returns a table sorted by descending power, with at most `N` peaks
separated by `MinSeparationHz`. Use this for marker-style readout.

## channelPower

```matlab
P_dB = vsa_app.measurements.channelPower(spec, fc, span);
```

Sums linear bin power inside `[fc - span/2, fc + span/2]`, applies the
ENBW correction needed for noise-like signals, and returns dB in the
spec's existing units (dBFS or dBm).

For a CW tone, channel power equals the tone amplitude squared. For
modulated noise-like signals, it equals the integrated power inside the
band.

## obw

```matlab
info = vsa_app.measurements.obw(spec, pct);   % pct default 99
% info.bw_hz, info.f_low_hz, info.f_high_hz, info.fc_hz
```

Occupied bandwidth: narrowest band containing `pct%` of total spectrum
power. For QPSK with symbol rate `Rs`, OBW-99 is approximately `Rs · 1.0`
to `Rs · 1.2` depending on pulse shape.

## acpr

```matlab
out = vsa_app.measurements.acpr(spec, channelDef);
% channelDef.MainCenter, MainBW, AdjOffsets (vector), AdjBW
% out.main_dB, out.adj_dB, out.acpr_dB = adj_dB - main_dB
```

Adjacent-channel power ratio. Returns the dB delta between each adjacent
channel and the main channel — typically negative (suppressed). Standard
values: 3GPP demands `acpr_dB <= -45 dB` for adjacent and `<= -50 dB` for
alternate channels.

## sfdr

```matlab
info = vsa_app.measurements.sfdr(spec, opts);
% info.sfdr_db, info.signal_freq_hz, info.spur_freq_hz
```

Spurious-free dynamic range: dB difference between the strongest peak
("signal") and the next strongest peak outside an exclusion zone.

## thd

```matlab
info = vsa_app.measurements.thd(spec, fundamentalHz, harmonics);
% info.thd_db, info.thd_pct, info.harmonics (table)
```

Total harmonic distortion at the named fundamental, summing the first
`harmonics` (default 5) harmonics. Useful for ADC linearity tests and
for AD9361 baseband-amplifier evaluation.

## Pattern: build a spec, then measure

The measurements never re-run an FFT — they always work off `spec`. So
the recipe is always the same:

```matlab
signal = vsa_app.importers.loadIQ(filename, opts);
spec   = vsa_app.dsp.computePSD(signal, struct('Window','hann','Units','dBFS/Hz'));

peaks  = vsa_app.measurements.peakSearch(spec);
chP    = vsa_app.measurements.channelPower(spec, 0, 100e3);
obw99  = vsa_app.measurements.obw(spec, 99);
acpr   = vsa_app.measurements.acpr(spec, struct('MainCenter',0,'MainBW',1e6, ...
                                                'AdjOffsets',[-2e6;2e6],'AdjBW',1e6));
```

Switching from peak search to channel power should never re-cost an FFT.
