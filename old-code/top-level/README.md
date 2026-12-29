# FPGA Top Level

**Xilinx Virtex-7**
- [100 MHz target clock](./leak_detector_constraints.xdc).
- Signed 12-bit sample input for the first integration test.
- 1-bit `leak_detected` output.

## Design

The [proposed wrapper](./leak_detector_top.v) connects the stages in the [FPGA leak detector](../../DSP/README.md#original-architecture). For the first integration test, the testbench supplies a known sample sequence in place of the [2–4 kHz bandpass filter](../bandpass-filter/README.md).

The wrapper and [integration testbench](./leak_detector_top_tb.v) are placeholders. The four modules below share `clk` and an active-high synchronous reset, `rst`.

| Source | Data | Valid signal in the wrapper | Destination |
|---|---|---|---|
| Filtered sample stream | `sample[11:0]` (signed) | `sample_valid` | [Energy Accumulator](../energy-accumulator/README.md) |
| Energy Accumulator | `energy[24:0]` | `energy_valid` | [Frame Accumulator](../frame-accumulator/README.md) |
| Frame Accumulator | `frame_energy[31:0]` | `frame_valid` | [Rolling Accumulator](../rolling-accumulator/README.md) |
| Rolling Accumulator | `rolling_energy[34:0]` | `rolling_valid` | [Leak Detector FSM](../leak-detector-fsm/README.md) |

Both the energy accumulator and the rolling accumulator have an output called `energy_valid`. The first pulses every four accepted samples. The proposed wrapper uses a separate wire, `rolling_valid`, to connect the rolling accumulator’s `energy_valid` output to the FSM’s `energy_valid` input.

## Verification

With the default frame size, the first rolling sum covers 4,000 samples. The next sum drops the oldest 500 samples and adds the newest 500. At 16 kS/s, the window spans 250 ms and advances every 31.25 ms.

Compare each rolling sum with a direct sum of squares over the same 4,000 accepted samples. Check alarm timing, gaps in `sample_valid` and resets during a partially filled window.
