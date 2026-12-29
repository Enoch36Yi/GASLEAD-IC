# Frame Accumulator

**Xilinx Virtex-7**
- 25-bit unsigned input.
- 32-bit unsigned output.
- Configurable frame size of 1–128 inputs.
- Written in Verilog using Vivado 2026.1.

## Design

The module accumulates incoming energy measurements until it has accepted `FRAME_SIZE` inputs. The default frame size is 125.

A 7-bit counter tracks the number of inputs already accumulated. When `energy_valid` is low, the counter and running sum hold their values. On the final valid input, the module includes that input in `frame_energy`, asserts `frame_valid` for one cycle and clears the running sum and counter.

### Arithmetic

$$
E_{\mathrm{frame}} = \sum_{i=0}^{N-1} E_i
$$

Each measurement from the [Energy Accumulator](../energy-accumulator/README.md) represents four vibration samples. With the default frame size, a frame contains 500 samples.

$$
N_{\mathrm{samples}} = 4(125) = 500
$$

At a sampling rate of 16 kHz,

$$
T_{\mathrm{frame}} = \frac{500}{16{,}000} = 31.25\ \mathrm{ms}
$$

The 32-bit accumulator accommodates the maximum possible sum of 128 unsigned 25-bit inputs.

## Verification

The [included testbench](./frame_accumulator_tb.v) sets `FRAME_SIZE=4` and checks 1,000 randomized frames after the directed tests.

A separate local RTL simulation covered every supported frame size. Tests included consecutive valid inputs, gaps within a frame, maximum input values and synchronous resets during accumulation.

- 128 frame configurations tested.
- 1,000 clock cycles per configuration.
- 128,000 simulation checks.
- 0 detected errors.
