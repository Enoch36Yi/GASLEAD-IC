# Microcontroller

**GASLEAD-IC research platform**
- Proposed MCU for initial integration — STM32H7S3.
- Separate SPI link to the [DSP](../DSP/README.md).
- 32 feature records per second.

## Design

The MCU compares each frame’s band powers with the pipe’s baseline and flags unusual changes in vibration. Separate alarm logic determines whether a flagged change warrants a leak alert.

<pre>
       <a href="../DSP/spi-feature-tx/README.md">DSP feature record</a>
                │ SPI + data ready
                ▼
╔═══════════════╧═══════════════╗
║              MCU              ║
╟───────────────────────────────╢
║         SPI Receiver          ║
║               ↓               ║
║     Baseline Calibration      ║
║               ↓               ║
║       Anomaly Detection       ║
║               ↓               ║
║        Alarm Decision         ║
╚═══════════════╤═══════════════╝
                ▼
      Wireless notification
</pre>

The MCU reads quiet frames as well as elevated ones. It checks the conversion ID and validity flags before updating its history. An interruption invalidates the affected window. A missing measurement cannot clear an active alarm.

### Anomaly Detection

The first comparison tests calibrated power thresholds and Isolation Forest on the same recordings. The earlier offline experiment also used three additional frequency bands, spectral concentration and voting over longer intervals. Reproducing that experiment requires [additional features](../DSP/feature-extractor/README.md#classifier-inputs) and a separate latency test.

### Lower-cost MCU

The [GASLEAD-NODE board](https://github.com/Enoch36Yi/GASLEAD-NODE/tree/main/hardware) uses a Pico 2 W. Its proposed acquisition path and the dedicated DSP provide two ways to test how much processing the MCU needs to do.

| Design | ADC rate | Analysis rate | Samples in 31.25 ms |
|---|---:|---:|---:|
| DSP research path | 2 MS/s | 16 kS/s | 500 |
| NODE bench target | 512 kS/s | 32 kS/s | 1,000 |

Both paths give 32 Hz bin spacing. Their filters, scaling and frame alignment still need to be matched before comparing power measurements. The NODE design uses its own ADC and Pico 2 W. A separate DSP chip is a production option.

With a dedicated DSP, a smaller MCU can keep the 32-record-per-second interface even at the full ADC rate. A [proposed 32-byte record](../DSP/spi-feature-tx/README.md) would give the MCU 1,024 bytes/s to read before SPI overhead. The choice of MCU depends on anomaly detection runtime, memory, power and the cost of the complete board.

### Wireless Notification

On the [Pico 2 W](https://pip-assets.raspberrypi.com/categories/1088-raspberry-pi-pico-2-w/documents/RP-008304-DS-4-pico-2-w-datasheet.pdf#page=18), the RP2350 talks to an onboard CYW43439 radio over SPI. The radio connects to a 2.4 GHz Wi-Fi network. The firmware design keeps measurements local and queues alerts and health updates for transmission. A network outage must leave acquisition running.

## Verification

- Compare the same time-aligned recordings on both paths. Check individual band powers before comparing alarm decisions.
- Measure the time from valve opening to the local alarm, missed events and false alarms per hour on independent trials.
- Queue wireless notifications separately. Disconnect and reconnect Wi-Fi under sustained load and check for lost measurements, queue overflow and delayed alerts.

[System architecture](../README.md#system-architecture) · [DSP interface](../DSP/spi-feature-tx/README.md)
