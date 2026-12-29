# Energy Accumulator

**Xilinx Virtex-7**
- 49 LUTs, 53 flip-flops, 1 DSP48E1.
- Internal timing met at 100 MHz.
- Setup slack of +7.821 ns.
- Hold slack of +0.164 ns.
- Written in Verilog using Vivado 2026.1.

## Design

The [energy accumulator](./energy_accumulator.v) squares signed 12-bit vibration samples and accumulates the results over four valid inputs.

On the fourth valid input, the module publishes the sum, asserts `energy_valid` for one clock cycle and clears the accumulator. It can accept the first sample of the next group on the following clock edge.

### Arithmetic

$$
E = \sum_{i=0}^{3} x_i^2
$$

The most negative 12-bit input has the largest magnitude, so four samples of −2,048 produce the maximum accumulated energy.

$$
E_{\max} = 4(-2048)^2 = 16{,}777{,}216
$$

| Signal | Width |
|---|---:|
| Signed sample | 12 bits |
| Squared sample | 23 bits |
| Accumulated energy | 25 bits |

## Verification

I developed a [self-checking Verilog testbench](./energy_accumulator_tb.v) with an independent reference model. Testing included both signed input extremes, invalid samples, consecutive windows and randomized resets.

- 1,005 completed windows.
- 0 detected errors.
