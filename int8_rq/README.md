# int8_rq — INT8 Requantization Unit IP

**Domain:** Edge-AI and Quantized Neural Network Inference

## Description

A fixed-point multiply-round-shift-saturate datapath that rescales signed 32-bit accumulator values into signed INT8 (`[-128, +127]`). Computes a 40-bit signed product, applies round-half-up biasing (`+ 2^(shift-1)`), arithmetic right-shifts, and clamps cleanly without overflow.

## Block Diagram

![INT8 Requantization Unit IP Block Diagram](block_diagram.png)

## Port Interface

| Port Name | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | System clock (rising-edge triggered) |
| `reset` | Input | 1 | Synchronous active-high reset |
| `valid_in` | Input | 1 | Input operands valid strobe |
| `data_in[31:0]` | Input (signed) | 32 | Signed 32-bit accumulator input |
| `scale[7:0]` | Input (signed) | 8 | Signed 8-bit fixed-point scale multiplier |
| `shift[4:0]` | Input | 5 | Right-shift exponent (`0..31`) |
| `data_out[7:0]` | Output (signed) | 8 | Rounded, shifted, saturated INT8 output |
| `valid_out` | Output | 1 | Output valid strobe |

## Contact & Attribution

- **Author:** Vedika Deepak Bhagyawant (B.Tech Electronics Engineering, NIELIT Chhatrapati Sambhajinagar)
- **GitHub:** [@vedikabhagyawant03-maker](https://github.com/vedikabhagyawant03-maker)
- **Program:** FOSSEE Semester Long Internship (Autumn 2026), IIT Bombay
