# CIC Decimator

The proposed fourth-order cascaded integrator-comb filter reduces the sample rate from 2 MS/s to 80 kS/s. It performs the first 25× rate reduction using additions and differences. The [compensation FIR](../compensation-fir/README.md) handles the remaining 5× reduction.

[FPGA architecture](../README.md#fpga-architecture)
