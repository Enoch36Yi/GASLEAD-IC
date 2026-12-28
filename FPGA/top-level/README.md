# FPGA Leak Detector Top Level

The [spectral pipeline](../README.md#fpga-architecture) connects the SPI receiver, both decimation stages, the spectral power engine, the rolling accumulators and the leak detector FSM. Each measurement retains the source sample index so the alarm can be aligned with a valve-opening timestamp.

The [combined accumulator](../energy-frame/README.md) belongs to the separate filtered comparison. The [original wrapper](../old/top-level/README.md) documents the four-module interface.

[FPGA architecture](../README.md#fpga-architecture)
