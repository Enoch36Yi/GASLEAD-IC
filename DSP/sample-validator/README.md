# Sample Validator

A repeated SPI read would count the same vibration sample twice. The [validator](./sample_validator.v) checks the 32-bit conversion ID, so two consecutive samples with identical amplitudes still pass.

I used AI to automate part of the testbench.

## Design

The [SPI receiver](../spi-receiver/README.md) supplies a signed 16-bit sample and its ID on `word_valid`. The validator registers its outputs on the rising edge of `clk`. A synchronous reset takes priority and clears all outputs and history.

| Input | `sample_valid` | `discontinuity` |
|---|:---:|:---:|
| Idle or retry of the last accepted ID | 0 | 0 |
| First word or next consecutive ID | 1 | 0 |
| Different, nonconsecutive ID | 1 | 1 |
| Overrun without a word | 0 | 1 |
| Overrun with a word, even a repeated ID | 1 | 1 |

`32'hFFFF_FFFF` to zero is consecutive. A backward jump also flags a gap. The validator assumes in-order delivery and holds the last sample and ID when no word is accepted.

An overrun clears the previous sequence history. When both flags are high, downstream processing must start a new window **with the current sample**.

## Verification

The [self-checking testbench](./sample_validator_tb.v) compares all four outputs against a reference model that subtracts consecutive IDs modulo 2³². It covers retries, signed limits, rollover, gaps, reset priority and overruns with and without data.

**10,047 checks passed** with 47 directed checks across 19 cases and 10,000 randomized cycles using seed `12345`.

```sh
iverilog -g2005 -s sample_validator_tb -o validator_sim sample_validator.v sample_validator_tb.v
vvp validator_sim
```

## Implementation

Vivado 2026.1, Virtex-7 `xc7vx485tffg1157-1`, [100 MHz clock](./sample_validator.xdc).

| Post-route result | Value |
|---|---:|
| LUTs / flip-flops | 25 / 51 |
| DSPs / block RAMs | 0 / 0 |
| Worst setup slack | +6.351 ns |
| Worst hold slack | +0.249 ns |

Timing covers internal register paths in an out-of-context build using `BUFGCTRL_X0Y0` as the clock source. The parent design supplies interface delays and board constraints.

[SPI receiver](../spi-receiver/README.md) · [DSP architecture](../README.md#dsp-architecture)
