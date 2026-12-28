# Rolling Accumulators

Each frequency band has a separate 48-bit sum of eight consecutive [frame powers](../band-power/README.md). An update replaces the oldest frame in each sum.

The proposed confirmation rule compares frames 1–8 with frames 10–17 in the same band. Frame 9 separates the windows. The first comparison needs 531.25 ms of continuous data. Each new frame advances both windows by 31.25 ms.

The [leak detector FSM](../leak-detector-fsm/README.md) receives a separate result for each band.

[FPGA architecture](../README.md#fpga-architecture)
