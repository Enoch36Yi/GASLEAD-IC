# Superseded Designs

This directory preserves the original four Verilog modules and their testbenches. I use them to compare frame timing, arithmetic and alarm behavior with the [streaming DSP](../README.md).

## FPGA Architecture

<pre>
                      ADC / <a href="../spi-receiver/README.md#verification">Emulated ADC</a>
                               │ SPI
                               ▼
╔══════════════════════════════╧══════════════════════════════╗
║                     <a href="./top-level/README.md">FPGA LEAK DETECTOR</a>                      ║
╟─────────────────────────────────────────────────────────────╢
║      <a href="./README.md#spi-receiver">SPI Receiver</a>        2 MS/s from the ADC                ║
║            ↓                                                ║
║        <a href="./README.md#decimator">Decimator</a>         2 MS/s to 16 kS/s                  ║
║            ↓                                                ║
║     <a href="./bandpass-filter/README.md">Bandpass Filter</a>      2–4 kHz, signed 12-bit samples     ║
║            ↓                                                ║
║   <a href="./energy-accumulator/README.md">Energy Accumulator</a>     4 samples per energy value         ║
║            ↓                                                ║
║    <a href="./frame-accumulator/README.md">Frame Accumulator</a>     125 values per 31.25 ms frame      ║
║            ↓                                                ║
║   <a href="./rolling-accumulator/README.md">Rolling Accumulator</a>    8 frames per 250 ms window         ║
║            ↓                                                ║
║    <a href="./leak-detector-fsm/README.md">Leak Detector FSM</a>     One decision per window update     ║
╚══════════════════════════════╤══════════════════════════════╝
                               │ leak_detected (1-bit alarm)
                               ▼
                     Wireless notification
</pre>

## Original Modules

| Module | What it does | Verification |
|---|---|---|
| [Energy Accumulator](./energy-accumulator/README.md) | Squares four valid signed 12-bit samples and publishes their sum. | [Testbench](./energy-accumulator/energy_accumulator_tb.v) |
| [Frame Accumulator](./frame-accumulator/README.md) | Combines 125 energy values into one 500-sample frame. | [Testbench](./frame-accumulator/frame_accumulator_tb.v) |
| [Rolling Accumulator](./rolling-accumulator/README.md) | Keeps the eight most recent frames and replaces the oldest on each update. | [Testbench](./rolling-accumulator/rolling_accumulator_tb.v) |
| [Leak Detector FSM](./leak-detector-fsm/README.md) | Asserts the alarm after two consecutive high readings and clears it after two consecutive low readings. | [Testbench](./leak-detector-fsm/leak_detector_fsm_tb.v) |

The [bandpass filter](./bandpass-filter/README.md) and [top level](./top-level/README.md) contain interface notes and placeholder Verilog. The four implemented modules start at the filtered sample input.

### SPI Receiver

The original plan called for 2 MS/s from the ADC over SPI. The [revised receiver](../spi-receiver/README.md) also accounts for repeated words and interrupted transfers.

### Decimator

The original design specified 16 kS/s at the filter input. The [revised decimator](../decimator/README.md) splits the rate change between a CIC stage and a compensation FIR.

## Why the Design Changed

| Original design | Revised design | Reason |
|---|---|---|
| Four samples per energy value, 125 values per frame | [Combined accumulator](../energy-frame/README.md) | No downstream module uses the intermediate four-sample sums. A single accumulator can produce the same frame total. |
| Energy in the 2–4 kHz band | [Two-band spectral power](../band-power/README.md) | The upper band alone missed all five small-leak recordings in the replay. |
| Two consecutive rolling measurements | [Separated windows](../preliminary-detector/README.md) | Adjacent windows share 3,500 of 4,000 samples. One impulse can trigger both readings. |

The combined accumulator is a separate time-domain comparison. The spectral path computes power directly from decimated samples.

## System Verification

Each of the four implemented modules has a self-checking testbench. The three accumulators also ran together for 13,000 simulated clock cycles. The rolling sum and valid signal matched the reference model on every cycle, including input gaps and resets.

One test shows why the alarm rule matters. With all other samples set to zero, a single sample of 32 at position 3,750 contributed 1,024 to two consecutive windows. The FSM asserted the alarm on the second reading. The thresholds of 1,000 and 700 are simulation settings.

[Browse the repository before the archive move](https://github.com/Enoch36Yi/GASLEAD-IC/tree/9713ca0f2ae3397159afd4bf07c118eaf5629a11/FPGA)
