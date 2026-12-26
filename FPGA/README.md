# FPGA Leak Detector

A streaming FPGA implementation of the [GASLEAD](../README.md) vibration analysis pipeline, written in Verilog and targeting the Xilinx Virtex-7.

## Background

GASLEAD collects vibration data at 2 million samples per second per channel. Over the course of a two-hour recording, this amounts to 14.4 billion samples per channel. During one of these recordings, my old laptop failed halfway through acquisition.

Our original software processed 60 million samples between consecutive leak classifications. During one field test, approximately 28 seconds elapsed between marking the valve open and receiving the next alarm.

I wanted to determine how much of this delay I could eliminate by processing vibration data during acquisition. My goal is to reduce the time from valve opening to the first alarm to **under one second** while reducing the computational workload on the GASLEAD node.

## FPGA Architecture

```text
             ADC / Emulated ADC
                      │
                      │ SPI
                      ▼
╔═══════════════════════════════════════════╗
║            FPGA LEAK DETECTOR             ║
╟───────────────────────────────────────────╢
║               SPI Receiver                ║
║                     ↓                     ║
║                 Decimator                 ║
║                     ↓                     ║
║              Bandpass Filter              ║
║                     ↓                     ║
║            Energy Accumulator             ║
║                     ↓                     ║
║             Frame Accumulator             ║
║                     ↓                     ║
║            Rolling Accumulator            ║
║                     ↓                     ║
║             Leak Detector FSM             ║
╚═════════════════════╤═════════════════════╝
                      ↓
             Leak classification
                      ↓
            Wireless notification
```

## Design Specifications

| Parameter | Proposed specification |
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

I’m starting with the 2–4 kHz band. I want to see how closely I can reproduce the software’s band power measurements by isolating that band and calculating the mean square of the filtered samples in hardware.

### [SPI Receiver](./spi-receiver/README)

The receiver will reconstruct individual vibration samples from the ADC’s serial output. The programmable ASIC will use the same SPI interface to replay recorded samples during testing.

### [Decimator](./decimator/README)

The decimator will apply anti-aliasing filters before reducing the sampling rate from 2 MS/s to 16 kS/s. This reduces the number of samples processed by subsequent modules by 99.2%.

### [Bandpass Filter](./bandpass-filter/README)

The filter will isolate vibration in the 2–4 kHz band before the samples are squared and accumulated.

### [Energy Accumulator](./energy-accumulator/README.md)

The energy accumulator squares and sums four valid vibration samples at a time. It passes one energy measurement to the frame accumulator for every four samples it accepts.

### [Frame Accumulator](./frame-accumulator/README.md)

The frame accumulator groups 125 energy measurements into a single 500-sample frame. At 16 kS/s, this preserves the 31.25 ms frame duration used in the original GASLEAD analysis.

### [Rolling Accumulator](./rolling-accumulator/README.md)

The rolling accumulator maintains the sum of the eight most recent frames. When frame nine arrives, it adds frame nine and subtracts frame one. This gives the detector 250 ms of vibration history with an updated measurement every 31.25 ms.

### [Leak Detector FSM](./leak-detector-fsm/README)

The final stage will evaluate consecutive energy measurements to determine when to issue or clear a leak alarm.

## System Verification

I’ll run the same recordings through the FPGA simulation and the existing Python analysis. For each 250 ms window, I’ll compare the mean square of the 4,000 filtered samples with the software’s 2–4 kHz band power over the same interval.

I’ll track the following measurements during testing.

- Relative error in 2–4 kHz band power.
- Detection latency following valve opening.
- False alarm frequency and missed detections.
- FPGA resource utilization and timing.
- Processing throughput.
