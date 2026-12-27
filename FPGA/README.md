# FPGA Leak Detector

A streaming FPGA implementation of the [GASLEAD](../README.md) vibration analysis pipeline, written in Verilog and targeting the Xilinx Virtex-7.

## Background

GASLEAD collects vibration data at 2 million samples per second per channel. Over the course of a two-hour recording, this amounts to 14.4 billion samples per channel. During one of these recordings, my old laptop failed halfway through acquisition.

Our original software processed 60 million samples between consecutive leak classifications. During one field test, approximately 28 seconds elapsed between marking the valve open and receiving the next alarm.

I designed the FPGA pipeline to process vibration data as the node acquires it. The target is **under one second** from valve opening to the first alarm.

## FPGA Architecture

<pre>
             ADC / <a href="../ASIC/README">Emulated ADC</a>
                      │
                      │ SPI
                      ▼
╔═══════════════════════════════════════════╗
║            <a href="#signal-processing">FPGA LEAK DETECTOR</a>             ║
╟───────────────────────────────────────────╢
║               <a href="./spi-receiver/README">SPI Receiver</a>                ║
║                     ↓                     ║
║                 <a href="./decimator/README">Decimator</a>                 ║
║                     ↓                     ║
║              <a href="./bandpass-filter/README">Bandpass Filter</a>              ║
║                     ↓                     ║
║            <a href="./energy-accumulator/README.md">Energy Accumulator</a>             ║
║                     ↓                     ║
║             <a href="./frame-accumulator/README.md">Frame Accumulator</a>             ║
║                     ↓                     ║
║            <a href="./rolling-accumulator/README.md">Rolling Accumulator</a>            ║
║                     ↓                     ║
║             <a href="./leak-detector-fsm/README.md">Leak Detector FSM</a>             ║
╚═════════════════════╤═════════════════════╝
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
| Frequency band | 2–4 kHz |
| Samples per frame | 500 |
| Frame duration | 31.25 ms |
| Rolling window | 250 ms |
| Window overlap | 87.5% |
| Measurement update rate | 32 Hz |
| Detection latency objective | <1 s |

## Signal Processing

The original GASLEAD analysis calculates spectral power across several frequency bands using the fast Fourier transform (FFT).

The FPGA design focuses on the 2–4 kHz band. It isolates that band with a digital filter and accumulates the squared samples. Dividing the rolling sum by 4,000 gives the mean square over the same 250 ms interval used for comparison with the FFT.

### [SPI Receiver](./spi-receiver/README)

The receiver reconstructs individual vibration samples from the ADC’s serial output. During replay, the programmable ASIC supplies recorded samples over the same SPI interface.

### [Decimator](./decimator/README)

The decimator applies anti-aliasing filters before reducing the sampling rate from 2 MS/s to 16 kS/s. This cuts the number of samples processed by subsequent modules by 99.2%.

### [Bandpass Filter](./bandpass-filter/README)

The bandpass filter isolates vibration in the 2–4 kHz band before the energy accumulator squares the samples.

### [Energy Accumulator](./energy-accumulator/README.md)

The energy accumulator squares and sums four valid vibration samples at a time. It passes one energy measurement to the frame accumulator for every four samples it accepts.

### [Frame Accumulator](./frame-accumulator/README.md)

The frame accumulator groups 125 energy measurements into a single 500-sample frame. At 16 kS/s, this preserves the 31.25 ms frame duration used in the original GASLEAD analysis.

### [Rolling Accumulator](./rolling-accumulator/README.md)

The rolling accumulator maintains the sum of the eight most recent frames. When frame nine arrives, it adds frame nine and subtracts frame one. This gives the detector 250 ms of vibration history with an updated measurement every 31.25 ms.

### [Leak Detector FSM](./leak-detector-fsm/README.md)

The state machine evaluates consecutive energy measurements to determine when to issue or clear a leak alarm.

## System Verification

### Accumulator simulation

The energy, frame and rolling accumulators ran together for **13,000 simulated clock cycles**. The rolling sum and `energy_valid` matched an independent reference model on every cycle, including gaps in the input stream and resets during accumulation.

### End-to-end test procedure

Run the same vibration recording through the FPGA simulation and the Python reference. Align both outputs by sample number. For each 250 ms window, compare the mean square of the 4,000 filtered samples with the 2–4 kHz band power from the FFT over the same interval.

| Metric | Measurement |
|---|---|
| Band power error | Absolute difference between the two power estimates divided by the nonzero Python reference value. |
| Detection latency | Samples from the valve-open marker to the first alarm divided by the original sampling rate. |
| False alarms | Alarms per hour of recorded leak-free operation. |
| Missed detections | Valve openings with no alarm before the valve closed, as a fraction of all openings tested. |
| Throughput | Maximum sustained input rate without dropped samples. |
| FPGA implementation | LUT, flip-flop, DSP and block RAM utilization, plus setup and hold slack after routing. |
