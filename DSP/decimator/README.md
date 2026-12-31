# CIC Decimator

**Fourth-order cascaded integrator-comb filter**
- 2 MS/s input.
- 80 kS/s output.
- Decimation factor of 25.
- 80 ns processing latency at 100 MHz.

## Design

The [CIC decimator](https://github.com/Enoch36Yi/GASLEAD-IC/blob/main/DSP/decimator/cic_decimator.v) performs the first rate reduction in the GASLEAD DSP pipeline. At 100 MHz, there are 50 clock cycles between ADC conversions. I used this time to share a single 35-bit adder across the integrator and comb stages.

With a differential delay of one, the unscaled DC gain is

$$
G = 25^4 = 390{,}625
$$

A signed 16-bit input requires 19 additional bits of growth. The design uses 35-bit wraparound arithmetic and rounds the output to 20 signed bits. The [Compensation FIR](https://github.com/Enoch36Yi/GASLEAD-IC/tree/main/DSP/compensation-fir) corrects the passband droop.

## Optimization

I replaced dynamic register indexing with rotating registers to reduce multiplexing. The fourth integrator also performs the first comb difference, eliminating one subtraction and one 35-bit delay register.

| Synthesis resource | Original | 1A | 1B | Savings |
|---|---:|---:|---:|---:|
| LUTs | 218 | 218 | 196 | **10.1%** |
| Flip-flops | 379 | 312 | 312 | **17.7%** |
| Logic LUTs | 218 | 183 | 161 | **26.1%** |
| Control sets | 12 | 11 | 9 | **25%** |

- **1A** — Integrator rotation.
- **1B** — Comb rotation.

Both optimizations preserved numerical accuracy and eight-clock processing latency.

## Verification

I used AI to automate the [self-checking testbench](https://github.com/Enoch36Yi/GASLEAD-IC/blob/main/DSP/decimator/cic_decimator_tb.v). It compares the RTL against direct convolution with a 97-tap reference filter, covering signed extremes, rounding, impulse response, discontinuities and conversion ID rollover.

**799,615 clock cycles. 640 verified outputs. Zero errors.**

## Implementation

**Xilinx Virtex-7** `xc7vx485tffg1157-1`  
Vivado 2026.1 · [100 MHz constraint](https://github.com/Enoch36Yi/GASLEAD-IC/blob/main/DSP/decimator/cic_decimator.xdc)

| Post-route result | Value |
|---|---:|
| LUTs | 193 |
| Flip-flops | 312 |
| DSPs / BRAM | 0 / 0 |
| Setup slack | +4.732 ns |
| Hold slack | +0.128 ns |
| Pulse width slack | +4.220 ns |

Internal timing met at 100 MHz in an out-of-context implementation.

[Sample Validator](https://github.com/Enoch36Yi/GASLEAD-IC/tree/main/DSP/sample-validator) · [DSP Architecture](https://github.com/Enoch36Yi/GASLEAD-IC/tree/main/DSP) · [Compensation FIR](https://github.com/Enoch36Yi/GASLEAD-IC/tree/main/DSP/compensation-fir)
