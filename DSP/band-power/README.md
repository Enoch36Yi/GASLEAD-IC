# Spectral Power Engine

**Research configuration**
- 500 samples per frame at 16 kS/s.
- Periodic Hann window.
- 32 Hz bin spacing.

## Design

The engine computes the spectral bins needed by the [feature extractor](../feature-extractor/README.md). Let $X[k]$ be the unwindowed transform of one frame. Applying a periodic Hann window in the frequency domain gives

$$
X_w[k] = \tfrac{1}{2}X[k] - \tfrac{1}{4}\left(X[k-1]+X[k+1]\right)
$$

Each band therefore needs one extra unwindowed bin at either end.

| Band | Bins in the power sum | Unwindowed bins |
|---|---:|---:|
| 250–500 Hz | 8–15 | 7–16 |
| 2–4 kHz | 63–124 | 62–125 |

### Arithmetic

The proposed implementation reuses sine and cosine coefficients across groups of four samples. The schedule model compares the same two bands and frame boundaries at 100 MHz and 32 updates per second.

| Schedule | Multiplications per frame | Time from final conversion to preliminary flags |
|---|---:|---:|
| Original | 53,780 | 20.76 µs |
| Two samples per step | 53,780 | 4.93 µs |
| Four samples per step | 35,428 | 4.93 µs |

Changing the schedule shortened the delay after the last sample. Grouping four samples cut the multiply count by another 34% while keeping that delay. These are model results. Hardware timing, SPI readout and classification require separate measurements.

## Verification

Compare the selected bins against a full transform of the same Hann-windowed frame. Drive single tones at the first and last included bins and just beyond each edge. Check both bands against the same end-of-frame conversion ID.

[Proposed RTL](../top-level/README.md#module-map) · [DSP architecture](../README.md#dsp-architecture)
