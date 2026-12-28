# Spectral Power Engine

Each 500-sample frame at 16 kS/s gives a frequency spacing of 32 Hz. The proposed engine applies a periodic Hann window and computes power in two bands.

| Band | Bins included in the power sum | Bins required before windowing |
|---|---:|---:|
| 250–500 Hz | 8–15 | 7–16 |
| 2–4 kHz | 63–124 | 62–125 |

The two 45-bit frame powers share one end-of-frame sample index. Both go directly to the [rolling accumulators](../evidence/README.md).

[FPGA architecture](../README.md#fpga-architecture)
