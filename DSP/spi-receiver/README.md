# SPI Receiver

**Research input**
- 2 MS/s per channel.
- Signed 16-bit sample and 32-bit conversion ID at the validator input.

## Design

The receiver reads an ADC or the [replay ASIC](../../ASIC/README.md). It assembles each complete word and passes it to the [sample validator](./sample-validator/README.md).

The conversion ID follows the acquisition event. A retry keeps its original ID. Incrementing a counter after every SPI read would turn a retry into a new sample.

At 2 MS/s the receiver has 500 ns per conversion. A 16-bit payload alone requires 32 Mbit/s. The ADC timing, framing and any metadata determine the actual SPI clock requirement. The internal ID does not require 32 extra bits on the wire when the receiver can track conversions locally.

## Verification

Read the same conversion twice, then read a new conversion of equal amplitude. Only the first and third reads should advance the [CIC](../decimator/README.md). Interrupt a word and verify that a partial sample never enters the stream.

[Proposed RTL](../top-level/README.md#module-map) · [DSP architecture](../README.md#dsp-architecture)
