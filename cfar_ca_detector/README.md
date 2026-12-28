# cfar_ca_detector — Cell-Averaging CFAR Detector IP

**Domain:** Adaptive Radar Target Detection

## Description

A division-free Cell-Averaging Constant False Alarm Rate (CA-CFAR) detector across 8 training cells. Replaces division and floating-point scaling with bit-shift arithmetic (`(CUT << 3) > (noise_sum << 1)`), outputting `detection`, `noise_sum`, and adaptive `threshold` with single-cycle latency.

## Block Diagram

![Cell-Averaging CFAR Detector IP Block Diagram](block_diagram.png)

## Port Interface

| Port Name | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | System clock (rising-edge triggered) |
| `rst` | Input | 1 | Synchronous/async active-high reset |
| `enable` | Input | 1 | Evaluation enable |
| `cut[7:0]` | Input | 8 | Cell Under Test magnitude sample |
| `train0..train7[7:0]` | Input | 8 x 8 | Eight surrounding training cells |
| `detection` | Output | 1 | HIGH when `cut_scaled > threshold` |
| `valid` | Output | 1 | Output valid strobe |
| `noise_sum[10:0]` | Output | 11 | Sum of 8 training cells |
| `threshold[11:0]` | Output | 12 | Adaptive threshold (`noise_sum << 1`) |

## Contact & Attribution

- **Author:** Vedika Deepak Bhagyawant (B.Tech Electronics Engineering, NIELIT Chhatrapati Sambhajinagar)
- **GitHub:** [@vedikabhagyawant03-maker](https://github.com/vedikabhagyawant03-maker)
- **Program:** FOSSEE Semester Long Internship (Autumn 2026), IIT Bombay
