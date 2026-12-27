# FPGA Leak Detector

A streaming FPGA implementation of the [GASLEAD](../README.md) vibration analysis pipeline, written in Verilog and targeting the Xilinx Virtex-7.

## Background

GASLEAD collects vibration data at 2 million samples per second per channel. Over the course of a two-hour recording, this amounts to 14.4 billion samples per channel. During one of these recordings, my old laptop failed halfway through acquisition.

Our original software processed 60 million samples between consecutive leak classifications. During one field test, approximately 28 seconds elapsed between marking the valve open and receiving the next alarm.

I designed the FPGA pipeline to process vibration data as the node acquires it. The target is **under one second** from valve opening to the first alarm.

## FPGA Architecture

The [top-level module](./top-level/README.md) connects all seven stages inside the FPGA. During acquisition, the ADC sends vibration samples over SPI. During replay, the [ASIC emulator](../ASIC/README) sends recorded samples over the same interface.

<pre>
                      ADC / <a href="../ASIC/README">Emulated ADC</a>
                               │ SPI
                               ▼
╔══════════════════════════════╧══════════════════════════════╗
║                     <a href="./top-level/README.md">FPGA LEAK DETECTOR</a>                      ║
╟─────────────────────────────────────────────────────────────╢
║      <a href="./spi-receiver/README">SPI Receiver</a>        2 MS/s from the ADC                ║
║            ↓                                                ║
║        <a href="./decimator/README">Decimator</a>         2 MS/s to 16 kS/s                  ║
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

The three accumulators and the FSM have Verilog implementations. The [first integration test](./top-level/README.md#verification) supplies signed 12-bit samples directly to the energy accumulator. This lets me test all four modules together while the SPI receiver, decimator and bandpass filter are in development.

## Design Specifications

| Parameter | Design target |
|---|---:|
| Target clock frequency | 100 MHz |
| Acquisition rate | 2 MS/s |
| Decimated sampling rate | 16 kS/s |
| Frequency band | 2–4 kHz |
| Samples per frame | 500 |
| Frame duration | 31.25 ms |
| Rolling window | 250 ms |
| Window overlap | 87.5% |
| Measurement update rate | 32 Hz |
| Detection latency objective | <1 s |

## Signal Processing

The original GASLEAD analysis calculates spectral power across several frequency bands using the fast Fourier transform (FFT).

The **bandpass filter** selects the 2–4 kHz vibration band. The **leak detector FSM** decides when the energy in that band warrants an alarm.

### [SPI Receiver](./spi-receiver/README)

The receiver reconstructs individual vibration samples from the ADC’s serial output. During replay, the programmable ASIC supplies recorded samples over the same SPI interface.

### [Decimator](./decimator/README)

The decimator applies anti-aliasing filters before reducing the sampling rate from 2 MS/s to 16 kS/s. This cuts the number of samples processed by subsequent modules by 99.2%.

### [Bandpass Filter](./bandpass-filter/README.md)

The filter passes the 2–4 kHz portion of the 16 kS/s stream to the energy accumulator. Filtering comes first because the rolling sum alone cannot tell the FSM which frequencies contributed to the energy.

### [Energy Accumulator](./energy-accumulator/README.md)

The energy accumulator squares and sums four valid vibration samples at a time. It passes one energy measurement to the frame accumulator for every four samples it accepts.

### [Frame Accumulator](./frame-accumulator/README.md)

The frame accumulator groups 125 energy measurements into a single 500-sample frame. At 16 kS/s, this preserves the 31.25 ms frame duration used in the original GASLEAD analysis.

### [Rolling Accumulator](./rolling-accumulator/README.md)

The rolling accumulator maintains the sum of the eight most recent frames. When frame nine arrives, it adds frame nine and subtracts frame one. This gives the detector 250 ms of vibration history with an updated measurement every 31.25 ms.

### [Leak Detector FSM](./leak-detector-fsm/README.md)

The FSM compares the 35-bit rolling sum directly against two thresholds. Two consecutive valid readings at or above the high threshold trigger the alarm. Two at or below the low threshold clear it. The current thresholds of 1,000 and 700 are simulation values.

At 16 kS/s, the first complete window contains 4,000 samples. Each update replaces 500 samples and retains 3,500. Two high readings can therefore come from overlapping portions of the same vibration event.

## System Verification

### Accumulator simulation

The energy, frame and rolling accumulators ran together for **13,000 simulated clock cycles**. The rolling sum and `energy_valid` matched an independent reference model on every cycle, including gaps in the input stream and resets during accumulation.

### Leak detector simulation

The FSM passed 28 directed checks and 10,000 randomized cycles against a counter-based reference model. These tests verify the alarm logic. Measuring detection accuracy requires replaying labeled GASLEAD recordings through the complete signal path.

### End-to-end test procedure

Run the same vibration recording through the FPGA simulation and the Python reference. Align the windows by sample number and account for filter delay and fixed-point scaling. For comparison with the 2–4 kHz FFT result, divide each rolling sum by 4,000 to obtain the mean square. This division is outside the FPGA alarm path.

Use labeled leak and baseline recordings to set both thresholds. Evaluate the thresholds on separate recordings and measure the time from the valve-open marker to the first alarm.

| Metric | Measurement |
|---|---|
| Band power error | Absolute difference between the two power estimates divided by the nonzero Python reference value. |
| Detection latency | Samples from the valve-open marker to the first alarm divided by the original sampling rate. |
| False alarms | Alarms per hour of recorded leak-free operation. |
| Missed detections | Valve openings with no alarm before the valve closed, as a fraction of all openings tested. |
| Throughput | Maximum sustained input rate without dropped samples. |
| FPGA implementation | LUT, flip-flop, DSP and block RAM utilization, plus setup and hold slack after routing. |
