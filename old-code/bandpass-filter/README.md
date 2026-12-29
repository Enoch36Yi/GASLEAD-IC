# Bandpass Filter

**Xilinx Virtex-7**
- Sampling rate of 16 kS/s.
- Target passband of 2–4 kHz.
- Signed 12-bit output to the [Energy Accumulator](../energy-accumulator/README.md).

## Design

The [bandpass filter](./bandpass_filter.v) sits between the [Decimator](../../DSP/README.md#decimator) and the Energy Accumulator. It selects the vibration band before the samples are squared and summed. The [Leak Detector FSM](../leak-detector-fsm/README.md) receives only the resulting energy measurement.

The Verilog file is a placeholder. Filter coefficients, fixed-point scaling and output rounding remain open design choices.

## Verification

Apply equal-amplitude tones at 1, 3 and 6 kHz to compare the response inside and outside the target band. Sweep across both band edges to measure gain and attenuation.

For [system verification](../../DSP/README.md#original-verification), compare the mean square of the filtered samples with the original 2–4 kHz FFT calculation over matched 250 ms windows. Account for filter delay and gain before calibrating the alarm thresholds.
