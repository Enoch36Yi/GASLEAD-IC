# Feature Extraction

**Two 45-bit frame powers**
- 250–500 Hz and 2–4 kHz.
- One shared conversion ID.

## Design

For each band, sum the squared real and imaginary components of the [windowed bins](../band-power/README.md). With the reference scaling factor $C$, the frame power is

$$
P_B = C\sum_{k\in B}\left(\operatorname{Re}(X_w[k])^2+\operatorname{Im}(X_w[k])^2\right)
$$

Forward both values to [rolling evidence](../evidence/README.md) and the [MCU interface](../spi-feature-tx/README.md). Keeping the individual frame powers lets the MCU inspect a change before the rolling window fills.

## Classifier Inputs

The earlier recording-level experiment also used 500–1,000 Hz, 2–2.25 kHz, 4.25–4.5 kHz and spectral concentration. The two sums discard information needed for those measurements. Reproducing the experiment requires access to additional bins and the original voting intervals.

## Verification

Compare each band independently with the reference at the same scale and frame alignment. Include silence, mixtures of tones, full-scale input and frequencies between bins. Recheck calibration when changing sensors, gain or sample rate.

[Proposed RTL](../top-level/README.md#module-map) · [DSP architecture](../README.md#dsp-architecture)
