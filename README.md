# GASLEAD-IC

GASLEAD is an autonomous clamp-on system that detects gas leaks through passive vibration monitoring.

GASLEAD-IC is my hardware research platform for processing pipe vibration in real time. I’m developing a streaming digital signal processor (DSP) on an FPGA so a microcontroller can detect changes in pipe vibration while acquisition continues.

## Projects

| Project | Purpose | Platform |
|---|---|---|
| [**Streaming DSP**](./DSP/README.md) | Extract vibration features and update both frequency bands every 31.25 ms. | Verilog on a Xilinx Virtex-7 FPGA |
| [**MCU**](./MCU/README.md) | Establish a baseline, detect anomalies and send alerts. | Embedded firmware |

## Background

At Electroimpact, an aerospace automation facility, a handheld survey found 13 compressed-air leaks across seven buildings. On a second visit 149 days later, surveyors found 42 in the same buildings. Neither survey established when the leaks began.

We developed GASLEAD to monitor compressed-air infrastructure continuously through vibrations measured at the pipe wall.

During one of our field tests, we marked the valve open about 11 minutes and 2 seconds into the recording. The next alarm came at 11 minutes and 30 seconds, about 28 seconds later.

**The objective is to reduce the time from valve opening to the first alarm to under one second.**

## Parallel GASLEAD architecture

| | GASLEAD-IC | [GASLEAD-NODE](https://github.com/Enoch36Yi/GASLEAD-NODE) |
|---|---|---|
| Acquisition | 2 MS/s | 512 kS/s |
| Processing rate | 16 kS/s | 32 kS/s |
| Processor | FPGA + proposed STM32H7 | Pico 2 W |
| Purpose | Hardware-accelerated DSP | Low-cost deployable node |

## System Architecture

<pre>
                          Pipe vibration
                                ↓
                   Piezoelectric accelerometer
                                ↓
                      Analog front end + <a href="./DSP/spi-receiver/README.md">ADC</a>
                                │ SPI
                                ▼
╔═══════════════════════════════╧═══════════════════════════════╗
║                         <a href="./DSP/README.md"><strong>STREAMING DSP</strong></a>                         ║
╟───────────────────────────────────────────────────────────────╢
║      Acquisition  →  Spectral features  →  Rolling sums       ║
╚═══════════════════════════════╤═══════════════════════════════╝
                                │ SPI + data ready
                                ▼
╔═══════════════════════════════╧═══════════════════════════════╗
║                              <a href="./MCU/README.md"><strong>MCU</strong></a>                              ║
╟───────────────────────────────────────────────────────────────╢
║     Calibration  →  Anomaly detection  →  Alarm decision      ║
╚═══════════════════════════════╤═══════════════════════════════╝
                                ▼
                      Wireless notification
</pre>

## [Streaming DSP](./DSP/README.md)

The original acquisition system recorded 2 million samples per second per channel. Our software made one decision every 30 seconds, after processing 60 million samples.

At that rate, each DSP frame represents 62,500 incoming samples. The MCU can read the first frame while the DSP collects the next one. Keeping the measurements available even when the pipe is quiet gives us a baseline for comparison.

| Design parameter | Research target |
|---|---:|
| FPGA clock | 100 MHz |
| Acquisition rate | 2 MS/s |
| Decimated sampling rate | 16 kS/s |
| Frequency bands | 250–500 Hz and 2–4 kHz |
| Rolling window | 250 ms |
| Feature updates | 32 per second |

The [sample validator](./DSP/spi-receiver/sample-validator/README.md) is implemented and tested. The remaining stages are documented in the [DSP architecture](./DSP/README.md#dsp-architecture). The [original accumulator designs](./DSP/old/README.md) remain available for comparison.

## [Microcontroller](./MCU/README.md)

The MCU reads both frequency bands over SPI and looks for changes from the pipe’s normal vibration pattern. I can compare anomaly detection methods on the same measurements without resynthesizing the FPGA.

The [GASLEAD-NODE prototype](https://github.com/Enoch36Yi/GASLEAD-NODE/tree/main/hardware) uses a Pico 2 W for acquisition and processing. It gives us a lower-cost design to compare against the dedicated DSP.

## From FPGA to ASIC

The FPGA is the research platform. Once the signal processing is verified, a dedicated DSP ASIC could take its place alongside a low-cost wireless MCU.

```text
Vibration sensor  →  DSP with analog front end and ADC  →  Wireless MCU
```

With our analog sensor, the three-block design requires an analog front end and ADC inside the DSP package. A digital sensor could provide those functions instead. The current Verilog starts at the digital interface.

## Development Environment

| Component | Technology |
|---|---|
| DSP design | Verilog |
| FPGA synthesis and implementation | AMD Vivado 2026.1 |
| RTL simulation | Vivado XSim, Icarus Verilog |
| Signal processing reference | Python |
