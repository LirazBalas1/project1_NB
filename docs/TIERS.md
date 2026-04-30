# Tiers

Modeled on Keysight VSA's licensing levels. The tiers describe practical
envelopes of capability — the underlying code itself does not enforce hard
limits. `vsa_app.util.Tier.check(tier, signal, nfft)` issues a warning if
a particular setup exceeds the named tier.

| Tier        | Max BW     | Max NFFT  | Typical hardware                  |
| ----------- | ---------- | --------- | --------------------------------- |
| Essentials  | 160 MHz    | 65,536    | AD9361 (61.44 MSPS), AD9371       |
| Standard    | 2.16 GHz   | 131,072   | RFSoC ZCU111, AD9082              |
| Advanced    | unlimited  | 409,601   | High-rate samplers, file replay   |

## Why advisory, not hard

A tier-based hard cap would prevent legitimate research use. Instead the
warnings exist to remind users when:

- A capture's BW is wider than the tier "should" allow (suggests you're
  past the comfortable region for that license tier).
- An NFFT is larger than expected (RBW finer than the tier targets).

If your setup genuinely needs 500,000-point FFTs, just ignore the warning
or use `'Advanced'`.

## Resolution math

```
RBW_Hz = ENBW_bins(window) · Fs / NFFT
```

`vsa_app.util.Tier.resolution(signal, nfft, windowName)` computes RBW
directly. With `nfft = 409601` and Hann window:

| fs           | RBW                |
| ------------ | ------------------ |
| 61.44 MSPS   | 225 Hz             |
| 160 MSPS     | 586 Hz             |
| 2.16 GSPS    | 7.91 kHz           |

## Streaming for high-rate

Standard / Advanced captures don't fit in RAM. Use `IQStreamReader`:

```matlab
reader = vsa_app.importers.loadIQStream('huge.bin', struct( ...
    'SampleType','int16','Endian','little','Fs',2.16e9));
total = reader.totalSamples();   % don't try to load this in one shot
chunk = reader.read(1024*1024);  % 1M samples = 16 MB doubles
% Process chunk → release → next chunk
reader.close();
```

The `loadIQ` one-shot path is only for files small enough to fit
comfortably in memory.
