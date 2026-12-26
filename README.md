# GASLEAD-IC

This repo contains the IC designs I’m working on for GASLEAD. I’m writing the FPGA leak detector in Verilog and the programmable ASIC in Hardcaml. The ASIC is my spin-off for [Jane Street's Protocol Emulator ASIC Competition](https://blog.janestreet.com/protocol-emulator-asic-competition/).

## Overall system architecture

**Acquisition**

Pipe vibration → Piezoelectric accelerometer → Signal conditioner → ADC → SPI → FPGA leak detector → Leak classification

**Implementation of this repo**

                  GASLEAD SYSTEM
                         │
         ┌───────────────┴───────────────┐
         │                               │
    Physical Sensor                    ASIC
         │                               │
         │                               │
        ADC                        Emulated ADC
         │                               │
         └───────────────┬───────────────┘
                         │ SPI
                         ▼
       ┌───────────────────────────────────┐
       │        FPGA         │
       │                                   │
       │   SPI Receiver               ⬜   │
       │          ↓                        │
       │   Decimator                  ⬜   │
       │          ↓                        │
       │   Bandpass Filter            ⬜   │
       │          ↓                        │
       │   ─── Filtered Samples ───────    │
       │          ↓                        │
       │   [Energy Accumulator]((https://github.com/Enoch36Yi/GASLEAD-IC/blob/main/FPGA/energy-accumulator/README)         ✅   │
       │          ↓                        │
       │   Frame Accumulator          🔨   │
       │          ↓                        │
       │   Rolling Accumulator        ✅   │
       │          ↓                        │
       │   Leak Detector FSM          ⬜   │
       │                                   │
       └─────────────────┬─────────────────┘
                         ↓
                 Leak Classification
                         ↓
                 Wireless Notification

## Background

GASLEAD is an autonomous clamp-on system that detects gas leaks through passive vibration monitoring.

At Electroimpact, an aerospace automation facility, a handheld survey found 13 compressed-air leaks across seven buildings. On a second visit 149 days later, surveyors found 42 in the same buildings. Neither survey could establish when any leak began.

When we induced a leak ourselves, I could go back through the recording and see when we marked the valve open. In one run, that was about 11 minutes and 2 seconds in. The next alarm came at 11 minutes and 30 seconds. That is a 28 second delay from pipe leak, to vibration.

GASLEAD collects vibration data at 2 million samples per second. Our software made a decision every 30 seconds, or once every 60 million samples. I wanted to see if I could get the time from opening the valve to the first alarm down to **under 1 second**.

# Detector

In [Detector](https://github.com/Enoch36Yi/GASLEAD-IC/blob/main/Detector/README), I’m implementing the 2–4 kHz band power calculation in Verilog so I can test shorter decision windows during acquisition. 

# ASIC

The idea behind [ASIC](https://github.com/Enoch36Yi/GASLEAD-IC/blob/main/ASIC/README) is that I should be able to unplug the ADC, plug in the emulator and run those same 30 seconds of data through my detector as many times as I’d like.
