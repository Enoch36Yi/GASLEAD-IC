# GASLEAD-IC

This repo contains the IC designs I’m working on for GASLEAD. I’m writing the FPGA leak detector in Verilog and the programmable ASIC in Hardcaml. The ASIC is my spin-off for [Jane Street's Protocol Emulator ASIC Competition](https://blog.janestreet.com/protocol-emulator-asic-competition/).

## Current Status
**Finished**

<a href="./FPGA/energy-accumulator/README.md">Energy Accumulator</a>

<a href="./FPGA/frame-accumulator/README.md">Frame Accumulator</a>

<a href="./FPGA/rolling-accumulator/README.md">Rolling Accumulator</a> 

<a href="./FPGA/leak-detector-fsm/README">Leak Detector FSM</a>


**WIP**

<a href="./FPGA/spi-receiver/README">SPI Receiver</a>

<a href="./FPGA/decimator/README">Decimator</a>

<a href="./FPGA/bandpass-filter/README">Bandpass Filter</a>  

<a href="./ASIC/README">ASIC emulating the ADC</a>


## Overall system architecture

I want to be able to unplug the ADC, plug in the ASIC and run a recording through the same FPGA design. Both use SPI. The box below shows the entire FPGA leak detector, from the SPI receiver through the final decision logic.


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
        ╔═══════════════════════════════════════════╗
        ║            <a href="./FPGA/README.md"><strong>FPGA LEAK DETECTOR</strong></a>             ║
        ╟───────────────────────────────────────────╢
        ║               <a href="./FPGA/spi-receiver/README">SPI Receiver</a>                ║
        ║                     ↓                     ║
        ║                 <a href="./FPGA/decimator/README">Decimator</a>                 ║
        ║                     ↓                     ║
        ║              <a href="./FPGA/bandpass-filter/README">Bandpass Filter</a>              ║
        ║                     ↓                     ║
        ║            <a href="./FPGA/energy-accumulator/README.md">Energy Accumulator</a>             ║
        ║                     ↓                     ║
        ║             <a href="./FPGA/frame-accumulator/README.md">Frame Accumulator</a>             ║
        ║                     ↓                     ║
        ║            <a href="./FPGA/rolling-accumulator/README.md">Rolling Accumulator</a>            ║
        ║                     ↓                     ║
        ║             <a href="./FPGA/leak-detector-fsm/README">Leak Detector FSM</a>             ║
        ╚═════════════════════╤═════════════════════╝
                              ↓
                     Leak classification
                              ↓
                    Wireless notification
</pre>

## Background

GASLEAD is an autonomous clamp-on system that detects gas leaks through passive vibration monitoring.

At Electroimpact, an aerospace automation facility, a handheld survey found 13 compressed-air leaks across seven buildings. On a second visit 149 days later, surveyors found 42 in the same buildings. Neither survey could establish when any leak began.

In one of our leak tests, we marked the valve open about 11 minutes and 2 seconds into the recording. The next alarm came at 11 minutes and 30 seconds. I wanted to know how much of those 28 seconds we spent waiting for the software to make its next decision.

GASLEAD collects vibration data at 2 million samples per second. Our software made a decision every 30 seconds, or once every 60 million samples. My goal is to get the time from opening the valve to the first alarm down to **under 1 second**.

## FPGA leak detector

I’m starting with the 2–4 kHz band we use in our vibration analysis. The [decimator](./FPGA/decimator/README) will apply an anti-aliasing filter before reducing the sample rate. The [bandpass filter](./FPGA/bandpass-filter/README) will then isolate the 2–4 kHz band.

The [energy accumulator](./FPGA/energy-accumulator/README.md) squares and sums four filtered samples at a time. The [frame accumulator](./FPGA/frame-accumulator/README.md) groups 125 of those sums into one 500-sample frame. The [rolling accumulator](./FPGA/rolling-accumulator/README.md) keeps the sum of the last eight frames. When frame nine comes in, it adds frame nine and subtracts frame one.

At the proposed rate of 16,000 filtered samples per second, those eight frames cover **250 ms** of vibration. The [leak detector FSM](./FPGA/leak-detector-fsm/README) would get an updated sum every **31.25 ms**. I’ll compare the mean square of those 4,000 samples with the 2–4 kHz band power our software calculates from the same recording.

## ASIC

I can open the same valve twice, but I can’t reproduce every vibration the accelerometer picked up the first time.

I’m programming the [ASIC](./ASIC/README) to emulate the ADC. A host computer feeds it the recorded samples. Each time I change a filter or an alarm threshold, I can run the same 30 seconds of data through the FPGA’s [SPI receiver](./FPGA/spi-receiver/README) again. I’ll count the samples between the valve marker and the first alarm so I can compare runs even when I slow down the replay.
