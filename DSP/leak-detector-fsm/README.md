# Leak Detector FSM

**Two-band comparison**

## Design

The earlier proposal placed the final alarm decision in the FPGA. In replay, the two-band rule flagged 9 of 28 control recordings. A single alarm bit would discard the individual measurements the MCU needs to distinguish a leak from a change in background vibration.

The [preliminary detector](../preliminary-detector/README.md) keeps the same-band comparison as a feature. The [MCU](../../MCU/README.md) receives both powers, rolling sums and flags on every frame and owns the alarm decision.

## Verification

Use the two-band rule as a reference when comparing preliminary flags. The [original four-state FSM](../old/leak-detector-fsm/README.md) has its own testbench and single-band simulation thresholds. Those thresholds use different units.

[DSP architecture](../README.md#dsp-architecture)
