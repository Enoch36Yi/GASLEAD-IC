# Programmable ASIC

**ADC replay for GASLEAD**
- Hardcaml / OCaml.
- Target process of IHP 130 nm CMOS5L.
- GASLEAD replay application for [Jane Street’s Protocol Emulator ASIC Competition](https://blog.janestreet.com/protocol-emulator-asic-competition/).

## Design

I can open the same valve twice, but I can’t reproduce every vibration the accelerometer picked up the first time.

In the proposed setup, the emulator takes the ADC’s place on the test bench. A host supplies a recording, and the emulator presents its samples to the [DSP’s SPI receiver](../DSP/spi-receiver/README.md). This gives each version of the DSP the same input at the same point in the recording.

<pre>
        Host computer
              ↓
    Programmable emulator
              │ SPI
              ▼
      <a href="../DSP/README.md">Streaming DSP</a>
              ↓
       <a href="../MCU/README.md">MCU classifier</a>
</pre>

## Verification

Replay a known segment twice and compare the accepted samples, conversion IDs and frame powers. Then repeat a read or interrupt a transfer at a known conversion. Check that the [validator](../DSP/spi-receiver/sample-validator/README.md) rejects duplicates and marks gaps.

## Production DSP ASIC

The emulator supplies test data. A future [production DSP ASIC](../README.md#from-fpga-to-asic) would process live sensor data using the validated FPGA design. Only the latter belongs in the proposed field node.

[System architecture](../README.md#system-architecture)
