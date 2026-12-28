# GASLEAD-IC

GASLEAD is an autonomous clamp-on system that detects gas leaks through passive vibration monitoring.

I’m developing a streaming FPGA leak detector in Verilog and a programmable protocol emulator ASIC in Hardcaml for GASLEAD.

## Projects

| Project | Description | Language |
|---|---|---|
| [**FPGA Leak Detector**](./FPGA/README.md) | Streaming vibration analysis and leak classification. | Verilog |
| [**Programmable ASIC**](./ASIC/README) | Protocol emulation and replay of recorded sensor data. | Hardcaml |

## Background

At Electroimpact, an aerospace automation facility, a handheld survey found 13 compressed-air leaks across seven buildings. On a second visit 149 days later, surveyors found 42 in the same buildings. Neither survey established when the leaks began.

We developed GASLEAD to monitor compressed-air infrastructure continuously through vibrations measured at the pipe wall.

During one of our field tests, we marked the valve open about 11 minutes and 2 seconds into the recording. The next alarm came at 11 minutes and 30 seconds, about 28 seconds later.

**The objective is to reduce the time from valve opening to the first alarm to under one second.**

## System Architecture

<pre>
      Live acquisition                  Bench replay
       Pipe vibration                Vibration recording
              ↓                               ↓
 Piezoelectric accelerometer            Host computer
              ↓                               │
     Signal conditioner                       │
              ↓                               ↓
             ADC                   <a href="./ASIC/README">ASIC emulating the ADC</a>
              │                               │
              └───────────────┬───────────────┘
                              │ SPI
                              ▼
                 ╔═════════════════════════╗
                 ║   <a href="./FPGA/README.md"><strong>FPGA LEAK DETECTOR</strong></a>    ║
                 ╚════════════╤════════════╝
                              ↓
                     Leak classification
                              ↓
                    Wireless notification
</pre>

## [FPGA Leak Detector](./FPGA/README.md)

GASLEAD collects vibration data at 2 million samples per second per channel. Our original software made one decision every 30 seconds, after processing 60 million samples.

I designed the FPGA pipeline to update a 250 ms measurement every 31.25 ms. Each update replaces one of eight frames. The [revised detector](./FPGA/README.md#fpga-architecture) measures two frequency bands. The [original accumulators and alarm logic](./FPGA/old/README.md) provide a single-band reference.

| Design parameter | Target |
|---|---:|
| FPGA | Xilinx Virtex-7 |
| Clock frequency | 100 MHz |
| Input sampling rate | 2 MS/s |
| Decimated sampling rate | 16 kS/s |
| Frequency bands | 250–500 Hz and 2–4 kHz |
| Measurement update rate | 32 Hz |
| Valve opening to first alarm | Under 1 s |

**[View the FPGA architecture, individual RTL modules and verification results →](./FPGA/README.md)**

## [Programmable ASIC](./ASIC/README)

I can open the same valve twice, but I can’t reproduce every vibration the accelerometer picked up the first time.

I’m developing the ASIC to emulate the ADC over SPI. A host computer supplies the recorded samples, so I can run the same recording through the FPGA after each design change. I can also introduce a communication error at a specific sample and trace its effect on the detector.

The ASIC is a separate development effort for [Jane Street’s Protocol Emulator ASIC Competition](https://blog.janestreet.com/protocol-emulator-asic-competition/). Replaying GASLEAD recordings is one application of the general-purpose emulator.

## Development Environment

| Component | Technology |
|---|---|
| FPGA design | Verilog |
| FPGA synthesis and implementation | AMD Vivado 2026.1 |
| ASIC design | Hardcaml / OCaml |
| ASIC target process | IHP 130 nm CMOS5L |
| RTL simulation | Vivado XSim, Icarus Verilog |
| Signal processing reference | Python |
