# Energy Accumulator

**Xilinx Virtex-7**
- 49 LUTs, 53 flip-flops, 1 DSP48E1.
- Internal timing met at 100 MHz.
- Setup slack of +7.821 ns.
- Hold slack of +0.164 ns.
- Written in Verilog using Vivado 2026.1.

## Purpose

The purpose of this build is to reduce the computational workload and processing delay in the GASLEAD analysis pipeline. The end goal is faster leak detection on a GASLEAD node.

GASLEAD collects vibration data at 2 million samples per second per channel. Over the course of a 2 hour recording, this amounts to 14.4 billion samples per channel. This resulted in my old laptop failing halfway through a 2 hour recording.

I developed this accumulator to perform a portion of the signal processing during data acquisition, reducing the amount of computation required during subsequent analysis.

## Design

The module accepts signed 12-bit vibration samples, squares each valid sample and accumulates the results over four valid samples, with each clk cycle only being able to accept one valid sample. A 25-bit output accommodates the maximum possible energy without overflow.

## Mathematical Reference

**Energy Accumulator**

$$
E = \sum_{i=0}^{3} x_i^2
$$

**Root Mean Square (RMS)**

$$
\mathrm{RMS} = \sqrt{\frac{1}{N}\sum_{i=0}^{N-1} x_i^2}
$$

The accumulator performs the squaring and summation portion of the RMS calculation.

## Verification

I developed a self-checking Verilog testbench with an independent reference model. Testing included signed input extremes, invalid samples, consecutive windows and randomized resets.

- 1,005 completed windows.
- 0 detected errors.
