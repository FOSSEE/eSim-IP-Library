# toa_unit — Time of Arrival (TOA) Unit IP

**Domain:** Pulsed Radar and Ultrasonic Ranging

## Description

A range-gated leading-edge threshold-crossing echo detector for pulsed radar ranging. Upon `tx_trig`, it counts elapsed clock cycles, rejects early near-field clutter before `min_toa_cfg`, latches `toa_counts` and `peak_mag_latch` on valid detection within `[min_toa_cfg, max_toa_cfg]`, and asserts `timeout_err` if `max_toa_cfg` is reached without an echo.

## Block Diagram

![Time of Arrival (TOA) Unit IP Block Diagram](block_diagram.png)

## Port Interface

| Port Name | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | System clock (rising-edge triggered) |
| `rst_n` | Input | 1 | Asynchronous active-low reset |
| `enable` | Input | 1 | Global enable |
| `clear_status` | Input | 1 | Synchronous clear for status flags |
| `tx_trig` | Input | 1 | Transmit trigger starting TOA window |
| `rx_mag[11:0]` | Input | 12 | Unsigned received echo envelope magnitude |
| `thresh_cfg[11:0]` | Input | 12 | Programmable detection threshold |
| `min_toa_cfg[15:0]` | Input | 16 | Lower range-gate bound |
| `max_toa_cfg[15:0]` | Input | 16 | Upper range-gate bound (timeout limit) |
| `toa_counts[15:0]` | Output | 16 | Latched TOA cycle count |
| `peak_mag_latch[11:0]` | Output | 12 | Peak magnitude observed in window |
| `toa_valid` | Output | 1 | Valid echo captured flag |
| `timeout_err` | Output | 1 | Window timeout error flag |
| `armed` | Output | 1 | Active waiting status |

## Contact & Attribution

- **Author:** Vedika Deepak Bhagyawant (B.Tech Electronics Engineering, NIELIT Chhatrapati Sambhajinagar)
- **GitHub:** [@vedikabhagyawant03-maker](https://github.com/vedikabhagyawant03-maker)
- **Program:** FOSSEE Semester Long Internship (Autumn 2026), IIT Bombay
