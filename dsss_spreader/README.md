# dsss_spreader — DSSS Spreader IP

**Domain:** Direct-Sequence Spread Spectrum Communications

## Description

A 7-chip Direct-Sequence Spread Spectrum (DSSS) transmitter core using the fixed maximal-length PN sequence `PN_CODE = 7'b1110100` (~8.45 dB processing gain). Latches each baseband bit on `data_valid` and emits 7 MSB-first XOR-spread chips.

## Block Diagram

![DSSS Spreader IP Block Diagram](block_diagram.png)

## Port Interface

| Port Name | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | System chip clock (rising-edge triggered) |
| `reset` | Input | 1 | Synchronous/async active-high reset |
| `enable` | Input | 1 | Global enable |
| `data_in` | Input | 1 | Serial baseband input bit |
| `data_valid` | Input | 1 | Input bit valid strobe |
| `chip_out` | Output | 1 | Spread chip output stream |
| `chip_valid` | Output | 1 | HIGH during 7 active output chip cycles |

## Contact & Attribution

- **Author:** Vedika Deepak Bhagyawant (B.Tech Electronics Engineering, NIELIT Chhatrapati Sambhajinagar)
- **GitHub:** [@vedikabhagyawant03-maker](https://github.com/vedikabhagyawant03-maker)
- **Program:** FOSSEE Semester Long Internship (Autumn 2026), IIT Bombay
