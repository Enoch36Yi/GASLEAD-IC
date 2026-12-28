# Compensation FIR

The 65-tap filter corrects the [CIC decimator](../decimator/README.md) passband droop and attenuates frequencies that would alias during the final 5× rate reduction. The [spectral power engine](../band-power/README.md) receives 16,000 samples per second.

[FPGA architecture](../README.md#fpga-architecture)
