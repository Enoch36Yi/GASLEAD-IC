# CIC Decimator

**Fourth-order cascaded integrator-comb filter**
- 2 MS/s input.
- 80 kS/s output.
- Decimation factor of 25.

## Design

The CIC performs the first rate reduction with adders and registers. Four integrators run on accepted samples. Four comb stages run at the reduced rate. With a differential delay of one, the DC gain is

$$
G = 25^4 = 390{,}625
$$

A signed 16-bit input needs 19 additional bits of growth. The reference uses 35-bit wraparound arithmetic. The [compensation FIR](../compensation-fir/README.md) corrects the passband droop.

## Verification

Compare the output against direct convolution for impulses, constant inputs and signed extremes. Check the decimation phase through idle cycles and 32-bit ID rollover. A [discontinuity](../spi-receiver/sample-validator/README.md) restarts the filter.

[Proposed RTL](../top-level/README.md#module-map) · [DSP architecture](../README.md#dsp-architecture)
