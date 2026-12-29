# SPI Feature Transmitter

**DSP to MCU**
- One complete record every 31.25 ms in steady operation.
- Separate SPI link and data-ready signal.

## Design

The DSP holds a complete record while the [MCU](../../MCU/README.md) clocks it out. The record includes quiet frames so calibration can continue without a preliminary trigger.

| Field | Purpose |
|---|---|
| 32-bit conversion ID | Identify the final source conversion for the frame. |
| Two 45-bit frame powers | Measure the two bands independently. |
| Two 48-bit rolling sums | Report the most recent eight frames per band. |
| Validity, gap and preliminary flags | Distinguish warm-up, interrupted acquisition and elevated measurements. |

The numerical fields total 218 bits. A proposed 32-byte record would leave 38 bits for flags and framing. At 32 records per second the DSP would send 1,024 bytes/s, excluding SPI transaction overhead. The wire format is still open.

## Verification

Read across an update boundary and check that the entire record belongs to one frame. Exercise a stalled reader and interrupted transactions. Report a missed record explicitly, preserve gap status until acknowledged and keep acquisition running.

[Proposed RTL](../top-level/README.md#module-map) · [DSP architecture](../README.md#dsp-architecture)
