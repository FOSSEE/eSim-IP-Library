# mti_filter — Moving Target Indicator (MTI) Filter IP

**Domain:** Pulsed Doppler Radar Clutter Suppression

## Description

A two-pulse signed FIR canceller (`y[n] = x[n] - x[n-1]`, transfer function `H(z) = 1 - z^-1`) that suppresses stationary zero-Doppler DC clutter while preserving moving-target returns. Both 16-bit signed inputs are explicitly sign-extended to 17 bits prior to subtraction to prevent arithmetic overflow across full-scale excursions.

## Block Diagram

![Moving Target Indicator (MTI) Filter IP Block Diagram](block_diagram.png)

## Port Interface

| Port Name | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | System clock (rising-edge triggered) |
| `rst_n` | Input | 1 | Asynchronous active-low reset |
| `enable` | Input | 1 | Clock enable |
| `in_valid` | Input | 1 | Input sample valid strobe |
| `sample_in[15:0]` | Input (signed) | 16 | Two's-complement input sample `x[n]` |
| `out_valid` | Output | 1 | Output sample valid strobe |
| `sample_out[16:0]` | Output (signed) | 17 | Sign-extended difference `x[n] - x[n-1]` |

## Contact & Attribution

- **Author:** Vedika Deepak Bhagyawant (B.Tech Electronics Engineering, NIELIT Chhatrapati Sambhajinagar)
- **GitHub:** [@vedikabhagyawant03-maker](https://github.com/vedikabhagyawant03-maker)
- **Program:** FOSSEE Semester Long Internship (Autumn 2026), IIT Bombay
