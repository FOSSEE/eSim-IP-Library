# line_buffer_3x3 — 3x3 Line Buffer IP

**Domain:** Real-Time Image Processing and Spatial Convolution

## Description

A streaming dual-row circular line buffer and 3-tap horizontal shift-register window generator (`IMG_WIDTH = 8` parameterizable). Converts 1D raster-scanned 8-bit pixels into concurrent 3x3 spatial neighborhoods (`p00..p22`) with boundary-gated `window_valid` to prevent horizontal wrap-around.

## Block Diagram

![3x3 Line Buffer IP Block Diagram](block_diagram.png)

## Port Interface

| Port Name | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | System clock (rising-edge triggered) |
| `rst_n` | Input | 1 | Asynchronous active-low reset |
| `pixel_valid` | Input | 1 | Input pixel valid strobe |
| `pixel_in[7:0]` | Input | 8 | Raster-scanned 8-bit grayscale pixel |
| `window_valid` | Output | 1 | HIGH when 3x3 window is in-bounds |
| `p00..p22[7:0]` | Output | 9 x 8 | Concurrent 3x3 spatial window pixels |

## Contact & Attribution

- **Author:** Vedika Deepak Bhagyawant (B.Tech Electronics Engineering, NIELIT Chhatrapati Sambhajinagar)
- **GitHub:** [@vedikabhagyawant03-maker](https://github.com/vedikabhagyawant03-maker)
- **Program:** FOSSEE Semester Long Internship (Autumn 2026), IIT Bombay
