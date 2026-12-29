# Streaming DSP

A digital signal processor for the [GASLEAD](../README.md) vibration analysis pipeline, written in Verilog and targeting the Xilinx Virtex-7.

## Background

At 2 million samples per second, a two-hour recording contains 14.4 billion samples per channel. During one of these recordings, my old laptop failed halfway through acquisition.

I designed the DSP to calculate the measurements we use for leak detection while the data is coming in. The DSP handles 2 million samples per second. The [MCU](../MCU/README.md) reads 32 feature records in that same second.

## DSP Architecture

<pre>
                          <a href="./spi-receiver/README.md">ADC</a>
                           │ SPI
                           ▼
╔══════════════════════════╧══════════════════════════╗
║                    <a href="./top-level/README.md"><strong>STREAMING DSP</strong></a>                    ║
╟─────────────────────────────────────────────────────╢
║                    <a href="./spi-receiver/README.md">SPI Receiver</a>                     ║
║                          ↓                          ║
║                  <a href="./sample-validator/README.md">Sample Validator</a>                   ║
║                          ↓                          ║
║                    <a href="./decimator/README.md">CIC Decimator</a>                    ║
║                          ↓                          ║
║                  <a href="./compensation-fir/README.md">Compensation FIR</a>                   ║
║                          ↓                          ║
║                <a href="./band-power/README.md">Spectral Power Engine</a>                ║
║                          ↓                          ║
║                 <a href="./feature-extractor/README.md">Feature Extraction</a>                  ║
║                          ↓                          ║
║                  <a href="./evidence/README.md">Rolling Evidence</a>                   ║
║                          ↓                          ║
║                <a href="./preliminary-detector/README.md">Preliminary Detection</a>                ║
║                          ↓                          ║
║               <a href="./spi-feature-tx/README.md">SPI Feature Transmitter</a>               ║
╚══════════════════════════╤══════════════════════════╝
                           │ SPI + data ready
                           ▼
                 <a href="../MCU/README.md">MCU Anomaly Detection</a>
</pre>

The [sample validator](./sample-validator/README.md) has RTL, a self-checking testbench and standalone timing results. The [module map](./top-level/README.md#module-map) lists the proposed files for the rest of the pipeline.

## Design Specifications

| Parameter | Research target |
|---|---:|
| Clock frequency | 100 MHz |
| Signed input width | 16 bits |
| Acquisition rate | 2 MS/s |
| Decimated sampling rate | 16 kS/s |
| Samples per frame | 500 |
| Frame duration | 31.25 ms |
| Rolling window | 250 ms |
| Window overlap | 87.5% |
| Measurement update rate | 32 Hz |

## Signal Processing

### [SPI Receiver](./spi-receiver/README.md) and [Sample Validator](./sample-validator/README.md)

Two consecutive conversions can have the same amplitude. The validator uses the conversion ID to distinguish a repeated read from a new sample. A gap starts a new measurement history.

### [CIC Decimator](./decimator/README.md) and [Compensation FIR](./compensation-fir/README.md)

The CIC reduces the rate to 80 kS/s. The FIR corrects the frequency response and filters the signal before the final reduction to 16 kS/s.

### [Spectral Power Engine](./band-power/README.md) and [Feature Extraction](./feature-extractor/README.md)

The 2–4 kHz rule missed all five small-leak recordings in an early replay. I added a second measurement at 250–500 Hz. Both measurements come from the same 500 samples and carry the same conversion ID.

### [Rolling Evidence](./evidence/README.md) and [Preliminary Detection](./preliminary-detector/README.md)

Adjacent windows share seven of eight frames. One impulse can raise both readings. The preliminary check compares two windows separated by a full frame and reports which band triggered.

### [SPI Feature Transmitter](./spi-feature-tx/README.md)

The MCU receives every complete frame, including quiet ones. It can collect baseline measurements before the first rolling window fills. The preliminary flag never gates transmission.

## System Verification

The [validator testbench](./sample-validator/sample_validator_tb.v) passed **10,047 checks**. The full DSP and the MCU interface still require integration testing.

In a software replay of 53 recordings, the two-band rule flagged all 15 leak recordings, all 10 scheduled valve openings and **9 of 28 controls**. That’s why the MCU receives both band powers and can compare them with the pipe’s baseline.

The fixed-point and floating-point models agreed on all 35,356 decisions at the original frame alignment. Across all 500 alignments, they disagreed on 179 of 17,678,000 decisions.

The 31.25 ms interval measures how often a new record is available. The [system test](../MCU/README.md#verification) measures elapsed time from valve opening to a local alarm and tracks wireless delivery separately.

I wrote the Verilog RTL by hand. I used AI to help generate test vectors, organize files, run regressions, compare architectures and write parts of the Python reference models.

<details>
<summary><strong>Superseded Designs</strong></summary>

### Original Architecture

The original design called for a 2–4 kHz bandpass filter followed by three accumulators and a four-state alarm.

<pre>
                      ADC / <a href="./spi-receiver/README.md#verification">Emulated ADC</a>
                               │ SPI
                               ▼
╔══════════════════════════════╧══════════════════════════════╗
║                     <a href="../old-code/top-level/README.md">FPGA LEAK DETECTOR</a>                      ║
╟─────────────────────────────────────────────────────────────╢
║      <a href="#spi-receiver">SPI Receiver</a>        2 MS/s from the ADC                ║
║            ↓                                                ║
║        <a href="#decimator">Decimator</a>         2 MS/s to 16 kS/s                  ║
║            ↓                                                ║
║     <a href="../old-code/bandpass-filter/README.md">Bandpass Filter</a>      2–4 kHz, signed 12-bit samples     ║
║            ↓                                                ║
║   <a href="../old-code/energy-accumulator/README.md">Energy Accumulator</a>     4 samples per energy value         ║
║            ↓                                                ║
║    <a href="../old-code/frame-accumulator/README.md">Frame Accumulator</a>     125 values per 31.25 ms frame      ║
║            ↓                                                ║
║   <a href="../old-code/rolling-accumulator/README.md">Rolling Accumulator</a>    8 frames per 250 ms window         ║
║            ↓                                                ║
║    <a href="../old-code/leak-detector-fsm/README.md">Leak Detector FSM</a>     One decision per window update     ║
╚══════════════════════════════╤══════════════════════════════╝
                               │ leak_detected (1-bit alarm)
                               ▼
                     Wireless notification
</pre>

### Original Modules

| Module | What it does | Verification |
|---|---|---|
| [Energy Accumulator](../old-code/energy-accumulator/README.md) | Squares four valid signed 12-bit samples and publishes their sum. | [Testbench](../old-code/energy-accumulator/energy_accumulator_tb.v) |
| [Frame Accumulator](../old-code/frame-accumulator/README.md) | Combines 125 energy values into one 500-sample frame. | [Testbench](../old-code/frame-accumulator/frame_accumulator_tb.v) |
| [Rolling Accumulator](../old-code/rolling-accumulator/README.md) | Keeps the eight most recent frames and replaces the oldest on each update. | [Testbench](../old-code/rolling-accumulator/rolling_accumulator_tb.v) |
| [Leak Detector FSM](../old-code/leak-detector-fsm/README.md) | Asserts the alarm after two consecutive high readings and clears it after two consecutive low readings. | [Testbench](../old-code/leak-detector-fsm/leak_detector_fsm_tb.v) |

The [bandpass filter](../old-code/bandpass-filter/README.md) and [top level](../old-code/top-level/README.md) contain interface notes and placeholder Verilog. The four implemented modules start at the filtered sample input.

### SPI Receiver

The original plan called for 2 MS/s from the ADC over SPI. The [revised receiver](./spi-receiver/README.md) also accounts for repeated words and interrupted transfers.

### Decimator

The original design specified 16 kS/s at the filter input. The [revised decimator](./decimator/README.md) splits the rate change between a CIC stage and a compensation FIR.

### Why the Design Changed

| Original design | Revised design | Reason |
|---|---|---|
| Four samples per energy value, 125 values per frame | [Combined accumulator](#combined-accumulator) | No downstream module uses the intermediate four-sample sums. A single accumulator can produce the same frame total. |
| Energy in the 2–4 kHz band | [Two-band spectral power](./band-power/README.md) | The upper band alone missed all five small-leak recordings in the replay. |
| Two consecutive rolling measurements | [Separated windows](./preliminary-detector/README.md) | Adjacent windows share 3,500 of 4,000 samples. One impulse can trigger both readings. |

### Combined Accumulator

The [energy accumulator](../old-code/energy-accumulator/README.md) and [frame accumulator](../old-code/frame-accumulator/README.md) together sum 500 squared samples. The proposed time-domain comparison uses one accumulator with the same 32-bit frame output. The [spectral engine](./band-power/README.md) computes power directly from decimated samples.

For a cycle-accurate comparison, sample 500 completes the sum. The next clock publishes it even if no new sample arrives. A valid sample on that edge starts the next frame. Reset cancels any pending result.

### Two-Band Reference Rule

The earlier FPGA proposal required two elevated windows in the same band, separated by one frame. In replay, that rule flagged 9 of 28 control recordings. A single alarm bit would discard the measurements needed to investigate those events.

The [preliminary detector](./preliminary-detector/README.md) now reports a flag for each band. Compare these flags against the two-band rule by conversion ID. The [MCU](../MCU/README.md) receives the powers, rolling sums and flags to assess anomalies. The [original four-state FSM](../old-code/leak-detector-fsm/README.md) uses single-band simulation thresholds in different units.

### Original Verification

Each of the four implemented modules has a self-checking testbench. The three accumulators also ran together for 13,000 simulated clock cycles. The rolling sum and valid signal matched the reference model on every cycle, including input gaps and resets.

One test shows why the alarm rule matters. With all other samples set to zero, a single sample of 32 at position 3,750 contributed 1,024 to two consecutive windows. The FSM asserted the alarm on the second reading. The thresholds of 1,000 and 700 are simulation settings.

[Browse the repository before the archive move](https://github.com/Enoch36Yi/GASLEAD-IC/tree/9713ca0f2ae3397159afd4bf07c118eaf5629a11/FPGA)

</details>
