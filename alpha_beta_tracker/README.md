# alpha_beta_tracker — Alpha-Beta Target Tracker IP

**Domain:** Kinematic Filtering and Radar Target Tracking

## Description

A fixed-point constant-gain recursive predictor-corrector filter (`alpha = 1/2`, `beta = 1/4`) that estimates smoothed 16-bit signed target position and velocity. Uses dyadic right-shift gains and 18-bit signed intermediate headroom to eliminate multipliers and overflow.

## Block Diagram

![Alpha-Beta Target Tracker IP Block Diagram](block_diagram.png)

## Port Interface

| Port Name | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | System clock (rising-edge triggered) |
| `rst` | Input | 1 | Synchronous active-high reset |
| `valid_in` | Input | 1 | New measurement valid strobe |
| `measurement[15:0]` | Input (signed) | 16 | Measured target position `z[k]` |
| `valid_out` | Output | 1 | Updated estimates valid strobe |
| `position_est[15:0]` | Output (signed) | 16 | Smoothed position estimate |
| `velocity_est[15:0]` | Output (signed) | 16 | Estimated target velocity |

## Contact & Attribution

- **Author:** Vedika Deepak Bhagyawant (B.Tech Electronics Engineering, NIELIT Chhatrapati Sambhajinagar)
- **GitHub:** [@vedikabhagyawant03-maker](https://github.com/vedikabhagyawant03-maker)
- **Program:** FOSSEE Semester Long Internship (Autumn 2026), IIT Bombay
