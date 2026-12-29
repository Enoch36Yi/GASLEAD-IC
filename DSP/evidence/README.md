# Rolling Evidence

**Two 48-bit rolling sums**
- Eight 45-bit powers per band.
- 250 ms window with a 31.25 ms update interval.

## Design

Each band keeps the seven preceding [frame powers](../feature-extractor/README.md). Adding the incoming power completes the eight-frame sum. Remove the oldest power before storing the running total for the next update.

$$
S_B[n] = \sum_{j=0}^{7} P_B[n-j]
$$

Frame 8 produces the first full sum. Frame 9 replaces frame 1. Both sums go to the [MCU](../spi-feature-tx/README.md) and the [preliminary detector](../preliminary-detector/README.md).

## Verification

Feed powers 1 through 9 into one band and zero into the other. The first two valid sums should be 36 and 44. Check maximum values, pointer wraparound and a gap immediately before the eighth frame. After a gap, require eight new complete frames.

[Proposed RTL](../top-level/README.md#module-map) · [DSP architecture](../README.md#dsp-architecture)
