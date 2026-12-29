# Compensation FIR

**65-tap finite impulse response filter**
- 80 kS/s input.
- 16 kS/s output.

## Design

The FIR compensates for the [CIC](../decimator/README.md) response and suppresses frequencies that would fold into the measurement bands during decimation. The engine only needs one output for every five input samples.

$$
y[m] = \sum_{i=0}^{64} h[i]\,x[5m-i]
$$

With symmetric coefficients, 32 sample pairs and the center tap require 33 coefficient products per output.

## Verification

Compare the fixed-point output with direct convolution. Sweep both [measurement bands](../feature-extractor/README.md) and their alias frequencies. Check gain, rounding, delay and recovery after an interruption. Expanding the analysis bandwidth or changing the sample rate requires a new response check.

[Proposed RTL](../top-level/README.md#module-map) · [DSP architecture](../README.md#dsp-architecture)
