## Patent pending so sources cannot be directly shared yet

# Microcontroller

We compared **seven anomaly detectors** across **53 recordings** of pipe vibration. A detector using just **eight thresholds** matched the combined Isolation Forest on every recording. Storing those eight numbers takes **64 bytes** in double precision.

## Anomaly Detection

The original forest detected all 15 leaks but raised false alarms on 11 of 12 no-leak recordings. **Two designs kept all 15 detections and cut false alarms from 11 to zero** in the same replay.

**Leaks** shows how often the detector caught a leak. **No Leaks** shows how often it correctly stayed quiet. **Balanced accuracy** is the average of those two success rates, giving each group equal weight.

| Detector | Leaks | No Leaks | Balanced accuracy |
|---|---:|---:|---:|
| Original directional forests | 15/15 | 1/12 | 54.17% |
| Neural autoencoder | 12/15 | 5/12 | 60.83% |
| Reference Isolation Forest | 15/15 | 9/12 | 87.5% |
| Thresholds + forest using yes/no inputs | 0/15 | 12/12 | 50% |
| Thresholds + forest using margins | 12/15 | 12/12 | 90% |
| **Combined Isolation Forest** | **15/15** | **12/12** | **100%** |
| **Eight calibrated thresholds** | **15/15** | **12/12** | **100%** |

**Some small leaks were quieter in one frequency band.** The combined forest checked for that pattern alongside unusually strong vibration in a second band. Removing just the 2–2.25 kHz low-power check cut small-leak detections from **5/5 to 3/5**.

The table covers 15 August leak recordings and 12 July no-leak recordings. Six more established the baseline and 20 tested valve positions separately. These were development tests. Field performance still needs independent verification.

## Design

The proposed STM32H7S3 reads a [DSP record](../DSP/spi-feature-tx/README.md) over SPI every 31.25 ms, even when the pipe is quiet. At 32 bytes per record, that’s **1,024 bytes per second**.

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

The DSP design currently reports two frequency bands. Running the full detector requires [more measurements](../DSP/feature-extractor/README.md#classifier-inputs) and the same voting periods used in software. A missing record invalidates the current window and cannot clear an alarm.

### Lower-cost MCU

| Design | ADC rate | Analysis rate | Samples per 31.25 ms |
|---|---:|---:|---:|
| [DSP](../DSP/README.md) + STM32H7S3 | 2 MS/s | 16 kS/s | 500 |
| [GASLEAD-NODE](https://github.com/Enoch36Yi/GASLEAD-NODE/tree/main/hardware) · Pico 2 W | 512 kS/s | 32 kS/s | 1,000 |

In software, we filtered the recordings from 2 MS/s through 512 kS/s to 32 kS/s. The reference forest, combined forest and the eight-threshold detector made **identical decisions in all 159 comparisons** on the original and reduced data.

### Wireless Notification

The design keeps decisions on the MCU and queues alerts if Wi-Fi drops.

## Verification

- Compare both boards on the same signal. Measure processing time, memory and power.
- Test new leaks and track missed detections and false alarms per hour. The goal is a local alarm in **under one second**.
- Disconnect Wi-Fi and check that measurement continues and queued alerts arrive after reconnection.

[System architecture](../README.md#system-architecture) · [DSP interface](../DSP/spi-feature-tx/README.md)
