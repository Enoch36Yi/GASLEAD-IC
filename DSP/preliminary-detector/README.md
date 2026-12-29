# Preliminary Detection

**One flag per frequency band**

## Design

Two adjacent [rolling sums](../evidence/README.md) share seven frames. A single disturbance can raise both. The preliminary rule checks two elevated windows in the same band, with one complete frame between them.

| Frames | Use |
|---|---|
| 1–8 | First window |
| 9 | Separating frame |
| 10–17 | Second window |

The first comparison spans 531.25 ms of continuous frame data. It advances one frame at a time. Each flag travels with the [feature record](../spi-feature-tx/README.md). The [MCU](../../MCU/README.md) decides whether to raise an alarm.

## Verification

Check a single impulse, sustained elevation in one band and elevation that switches bands. A break in acquisition clears both histories. Compare flags by conversion ID against the [two-band reference rule](../README.md#two-band-reference-rule).

[Proposed RTL](../top-level/README.md#module-map) · [DSP architecture](../README.md#dsp-architecture)
