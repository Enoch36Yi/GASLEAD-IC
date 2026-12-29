# DSP Top Level

**Xilinx Virtex-7**
- 100 MHz target clock.
- SPI acquisition and a separate MCU readout port.
- Proposed wrapper `gaslead_dsp_top.v`.

## Design

The DSP accepts conversion data and publishes one feature record per complete frame. A slow MCU read must never stall the ADC receiver. The [original wrapper](../old/top-level/README.md) describes the earlier single-band design.

### Module Map

The validator links to the existing Verilog. The remaining filenames describe the planned source layout.

| Stage | Verilog | Output |
|---|---|---|
| [SPI Receiver](../spi-receiver/README.md) | `spi_receiver.v` | Sample, conversion ID, word valid and overrun |
| [Sample Validator](../spi-receiver/sample-validator/README.md) | [`sample_validator.v`](../spi-receiver/sample-validator/sample_validator.v) | Accepted sample, ID, valid and discontinuity |
| [CIC Decimator](../decimator/README.md) | `cic_decimator.v` | 80 kS/s stream |
| [Compensation FIR](../compensation-fir/README.md) | `compensation_fir.v` | 16 kS/s stream |
| [Spectral Power Engine](../band-power/README.md) | `band_power.v` | Selected windowed bins |
| [Feature Extraction](../feature-extractor/README.md) | `feature_extractor.v` | Two frame powers |
| [Rolling Evidence](../evidence/README.md) | `rolling_evidence.v` | Two eight-frame sums and validity |
| [Preliminary Detection](../preliminary-detector/README.md) | `preliminary_detector.v` | Per-band flags and validity |
| [SPI Feature Transmitter](../spi-feature-tx/README.md) | `spi_feature_tx.v` | Complete record and data-ready signal |

### Timing

Carry the source conversion ID through every stage. At 2 MS/s, consecutive frame IDs advance by 62,500 modulo 2³². Use separate counters for the two decimation phases so the ID can wrap without moving the frame boundary.

| Complete frame | First available measurement |
|---|---|
| 1 | Both frame powers |
| 8 | Both rolling sums |
| 17 | First pair of separated windows |

## Verification

For each accepted conversion, compare the resulting frame ID and measurements to the reference. An idle cycle holds the history. A gap cancels incomplete work. If `sample_valid` and `discontinuity` arrive together, the current sample starts the new history.

Repeat with an MCU read that spans a frame boundary, then with the reader disconnected. Check acquisition continuity separately from lost records.

[DSP architecture](../README.md#dsp-architecture) · [MCU](../../MCU/README.md)
