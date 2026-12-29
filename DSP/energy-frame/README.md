# Combined Energy and Frame Accumulator

**Filtered comparison**

## Design

The [energy accumulator](../old/energy-accumulator/README.md) and [frame accumulator](../old/frame-accumulator/README.md) together sum 500 squared samples. The proposed replacement performs that sum directly and preserves the 32-bit frame interface.

## Verification

For a cycle-accurate comparison, sample 500 completes the sum. The next clock publishes it even if no new sample arrives. A valid sample on that edge starts the next frame. Reset cancels any pending result.

This module takes filtered samples. The [spectral power engine](../band-power/README.md) produces its own frame powers.

[DSP architecture](../README.md#dsp-architecture)
