# Leak Detector FSM

The proposed alarm rule accepts two elevated windows in the same band, separated by one frame. A high reading in one band followed by a high reading in the other cannot confirm a leak.

The [original FSM](../old/leak-detector-fsm/README.md) uses single-band energy thresholds of 1,000 and 700 for simulation. The new spectral measurements use different units. Thresholds and the recovery rule require calibration against labeled recordings.

[FPGA architecture](../README.md#fpga-architecture)
