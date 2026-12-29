# FPGA Leak Detector

A streaming FPGA implementation of the [GASLEAD](../README.md) vibration analysis pipeline, written in Verilog and targeting the Xilinx Virtex-7.

## Background

GASLEAD collects vibration data at 2 million samples per second per channel. Over the course of a two-hour recording, this amounts to 14.4 billion samples per channel. During one of these recordings, my old laptop failed halfway through acquisition.

Our original software processed 60 million samples between consecutive leak classifications. During one field test, approximately 28 seconds elapsed between marking the valve open and receiving the next alarm.

I designed the FPGA pipeline to process vibration data as the node acquires it. The target is **under one second** from valve opening to the first alarm.


AI was used to automate rudimentary and tedious test-vector generation, and file organization. A portion of the regression execution and python reference functions, were automated.

Mathematical algorithms, Verilog architecture/RTL, and hardware optimization were all worked by hand. Much of the numeric analysis was already conducted through previous work.

## FPGA Architecture

The proposed detector tracks two frequency bands from the same samples. The [original Verilog modules and testbenches](./old/README.md) provide the single-band comparison.

<pre>
                  ADC / <a href="../README.md#programmable-asic">Emulated ADC</a>
                           │ SPI
                           ▼
╔══════════════════════════╧══════════════════════════╗
║                 <a href="./top-level/README.md">FPGA LEAK DETECTOR</a>                  ║
╟─────────────────────────────────────────────────────╢
║                    <a href="./spi-receiver/README.md">SPI Receiver</a>                     ║
║                          ↓                          ║
║                    <a href="./decimator/README.md">CIC Decimator</a>                    ║
║                          ↓                          ║
║                  <a href="./compensation-fir/README.md">Compensation FIR</a>                   ║
║                          ↓                          ║
║                <a href="./band-power/README.md">Spectral Power Engine</a>                ║
║            ┌─────────────┴─────────────┐            ║
║            ▼                           ▼            ║
║       250–500 Hz                    2–4 kHz         ║
║       <a href="./evidence/README.md">Rolling Sum</a>                 <a href="./evidence/README.md">Rolling Sum</a>       ║
║            └─────────────┬─────────────┘            ║
║                          ▼                          ║
║                  <a href="./leak-detector-fsm/README.md">Leak Detector FSM</a>                  ║
╚══════════════════════════╤══════════════════════════╝
                           ↓
                  Leak classification
                           ↓
                 Wireless notification
</pre>

## Design Specifications

| Parameter | Design target |
|---|---:|
| Target clock frequency | 100 MHz |
| Acquisition rate | 2 MS/s |
| Decimated sampling rate | 16 kS/s |
| Frequency bands | 250–500 Hz and 2–4 kHz |
| Samples per frame | 500 |
| Frame duration | 31.25 ms |
| Rolling window | 250 ms |
| Window overlap | 87.5% |
| Measurement update rate | 32 Hz |
| Valve opening to first alarm | Under 1 s |

## Signal Processing

### [SPI Receiver](./spi-receiver/README.md)

The receiver reconstructs each sample from the ADC or [programmable ASIC](../README.md#programmable-asic). Only a fresh conversion advances the sample count.

### [Decimator](./decimator/README.md)

A fourth-order CIC decimator reduces the sample rate to 80 kS/s. A [65-tap compensation FIR](./compensation-fir/README.md) corrects the passband response and reduces the rate to 16 kS/s.

### [Spectral Power Engine](./band-power/README.md)

Each 500-sample frame produces two power measurements. The engine evaluates only the frequency bins needed for the 250–500 Hz and 2–4 kHz bands and their Hann window calculations.

### [Rolling Accumulator](./evidence/README.md)

Each band has its own eight-frame sum. Replacing the oldest frame every 31.25 ms gives the detector 32 updates per second.

### [Leak Detector FSM](./leak-detector-fsm/README.md)

Consecutive updates share seven of eight frames. A single disturbance can appear in both. The proposed rule requires two elevated 250 ms windows in the same band, with one frame between them.

## System Verification

I added the 250–500 Hz band after the 2–4 kHz rule missed all five small-leak recordings. In a software replay of 53 recordings, the two-band rule flagged all 15 leak recordings and all 10 recordings with scheduled valve openings. It also flagged **9 of 28 control recordings**.

The fixed-point model and floating-point reference agreed on all 35,356 decisions at the original frame alignment. Across all 500 frame alignments, they disagreed on 179 of 17,678,000 decisions.

These comparisons check the arithmetic. Measuring detection latency and false alarms requires independent field recordings with valve timestamps and confirmed leak-free intervals.

<details>
<summary><strong>Superseded Designs</strong></summary>

### Original Architecture

The original design called for a 2–4 kHz bandpass filter followed by three accumulators and a four-state alarm.

<pre>
                      ADC / <a href="../README.md#programmable-asic">Emulated ADC</a>
                               │ SPI
                               ▼
╔══════════════════════════════╧══════════════════════════════╗
║                     <a href="./old/top-level/README.md">FPGA LEAK DETECTOR</a>                      ║
╟─────────────────────────────────────────────────────────────╢
║      <a href="./old/README.md#spi-receiver">SPI Receiver</a>        2 MS/s from the ADC                ║
║            ↓                                                ║
║        <a href="./old/README.md#decimator">Decimator</a>         2 MS/s to 16 kS/s                  ║
║            ↓                                                ║
║     <a href="./old/bandpass-filter/README.md">Bandpass Filter</a>      2–4 kHz, signed 12-bit samples     ║
║            ↓                                                ║
║   <a href="./old/energy-accumulator/README.md">Energy Accumulator</a>     4 samples per energy value         ║
║            ↓                                                ║
║    <a href="./old/frame-accumulator/README.md">Frame Accumulator</a>     125 values per 31.25 ms frame      ║
║            ↓                                                ║
║   <a href="./old/rolling-accumulator/README.md">Rolling Accumulator</a>    8 frames per 250 ms window         ║
║            ↓                                                ║
║    <a href="./old/leak-detector-fsm/README.md">Leak Detector FSM</a>     One decision per window update     ║
╚══════════════════════════════╤══════════════════════════════╝
                               │ leak_detected (1-bit alarm)
                               ▼
                     Wireless notification
</pre>

The [combined accumulator](./energy-frame/README.md) replaces the first two accumulators in the filtered comparison. The spectral engine produces frame power directly, so it bypasses both.

[Original modules, testbenches and design changes →](./old/README.md)

</details>
