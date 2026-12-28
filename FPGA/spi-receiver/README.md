# SPI Receiver

The receiver accepts a fresh ADC conversion over SPI and passes the sample and its sequence number to the [CIC decimator](../decimator/README.md). An interrupted transfer or a repeated conversion must be distinguishable from two consecutive samples with the same value.

[FPGA architecture](../README.md#fpga-architecture)
