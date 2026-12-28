# argmax_8 — 8-Input Argmax IP

**Domain:** Edge-AI Classification and Peak Index Selection

## Description

A purely combinational 8-input maximum-value and index selector with deterministic lowest-index tie-breaking (`strict >` comparator chain). Returns both the winning 8-bit unsigned score and its 3-bit index in zero clock cycles.

## Block Diagram

![8-Input Argmax IP Block Diagram](block_diagram.png)

## Port Interface

| Port Name | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `in0..in7[7:0]` | Input | 8 x 8 | Eight 8-bit unsigned candidate inputs |
| `max_value[7:0]` | Output | 8 | Maximum unsigned value among `in0..in7` |
| `max_index[2:0]` | Output | 3 | 3-bit winning index (`0..7`) |
| `valid` | Output | 1 | Continuously asserted HIGH (`1'b1`) |

## Contact & Attribution

- **Author:** Vedika Deepak Bhagyawant (B.Tech Electronics Engineering, NIELIT Chhatrapati Sambhajinagar)
- **GitHub:** [@vedikabhagyawant03-maker](https://github.com/vedikabhagyawant03-maker)
- **Program:** FOSSEE Semester Long Internship (Autumn 2026), IIT Bombay
