# Leak Detector FSM

**Xilinx Virtex-7**
- 35-bit unsigned rolling energy input.
- 1-bit leak alarm output.
- Four states encoded in two bits.
- Written in Verilog using Vivado 2026.1.

## Design

The [Rolling Accumulator](../rolling-accumulator/README.md) updates the 250 ms energy window every 31.25 ms. At [100 MHz](./leak_detector_constraints.xdc), that leaves 3,125,000 clock cycles between updates. The [state machine](./leak_detector_fsm.v) uses `energy_valid` to count each measurement once.

I used two thresholds to keep the alarm from switching on and off as the energy fluctuates near the detection threshold. Two consecutive valid measurements at or above `HIGH_THRESHOLD` assert `leak_detected`. Two consecutive valid measurements at or below `LOW_THRESHOLD` clear it.

### State transitions

Each row gives the next state for a valid energy measurement. The alarm stays high throughout `LEAK` and `RECOVERY`.

| Current state | At or below low threshold | Between thresholds | At or above high threshold |
|---|---|---|---|
| `BASELINE` | `BASELINE` | `BASELINE` | `SUSPECTED` |
| `SUSPECTED` | `BASELINE` | `BASELINE` | `LEAK` |
| `LEAK` | `RECOVERY` | `LEAK` | `LEAK` |
| `RECOVERY` | `BASELINE` | `LEAK` | `LEAK` |

The state holds between valid measurements. A synchronous reset takes priority and returns the detector to `BASELINE`.

## Verification

I developed a [self-checking Verilog testbench](./leak_detector_fsm_tb.v) that uses separate counters for consecutive high and low measurements to predict the alarm output.

Testing included isolated spikes, readings exactly at both thresholds, gaps between valid measurements and resets during an active alarm. The simulation thresholds of 1,000 and 700 have not been calibrated against GASLEAD recordings.

- 28 directed checks.
- 10,000 randomized clock cycles using seed 12345.
- 0 detected errors.
