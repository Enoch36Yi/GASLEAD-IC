# Rolling Accumulator

**Xilinx Virtex-7**
- 32-bit unsigned input.
- 35-bit unsigned output.
- Eight-entry circular buffer.
- Written in Verilog using Vivado 2026.1.

## Design

The [rolling accumulator](./rolling_accumulator.v) maintains the sum of the eight most recently accepted frame energies using a circular buffer and a 3-bit write pointer.

The module asserts `energy_valid` for the first time on the eighth valid frame. Each subsequent valid frame replaces the oldest entry. The module subtracts the outgoing energy and adds the incoming energy to update the sum.

This reduces the arithmetic required for each update from seven additions to one addition and one subtraction.

### Arithmetic

**Direct calculation**

$$
E_{\mathrm{rolling}}[n] = \sum_{i=0}^{7} E_{\mathrm{frame}}[n-i]
$$

**Implemented calculation**

$$
E_{\mathrm{rolling}}[n] = E_{\mathrm{rolling}}[n-1] + E_{\mathrm{frame}}[n] - E_{\mathrm{frame}}[n-8]
$$

With the [Frame Accumulator](../frame-accumulator/README.md) set to 125 inputs and a filtered sampling rate of 16 kHz, each new frame replaces one eighth of the window.

| Parameter | Value |
|---|---:|
| Frame duration | 31.25 ms |
| Window duration | 250 ms |
| Window overlap | 87.5% |
| Buffer storage | 256 bits |

## Verification

I developed a [self-checking Verilog testbench](./rolling_accumulator_tb.v) with a reference model that recalculates the sum of all eight buffer entries after each valid input.

Testing included pointer wraparound, buffer initialization, maximum input values, invalid frames and resets during accumulation.

- 1,063 clock cycles tested.
- 233 completed windows.
- 66 reset cycles.
- 0 detected errors.
