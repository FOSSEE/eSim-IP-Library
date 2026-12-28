# pdwb76 — Pulse Descriptor Word (PDW) Builder IP

**Domain:** Electronic Warfare (EW) and ELINT Receivers

## Description

A synchronous 76-bit emitter descriptor packer that atomically concatenates Time of Arrival (`toa_in[31:0]`), Pulse Width (`pw_in[15:0]`), carrier frequency (`freq_in[15:0]`), and peak amplitude (`amplitude_in[11:0]`) on a single `pulse_valid` strobe with zero inter-bus skew.

## Block Diagram

![Pulse Descriptor Word (PDW) Builder IP Block Diagram](block_diagram.png)

## Port Interface

| Port Name | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | System clock (rising-edge triggered) |
| `rst` | Input | 1 | Asynchronous active-high reset |
| `pulse_valid` | Input | 1 | Input parameters valid strobe |
| `toa_in[31:0]` | Input | 32 | Time of Arrival timestamp |
| `pw_in[15:0]` | Input | 16 | Pulse width measurement |
| `freq_in[15:0]` | Input | 16 | RF/IF carrier frequency word |
| `amplitude_in[11:0]` | Input | 12 | Pulse peak amplitude |
| `pdw_out[75:0]` | Output | 76 | Concatenated 76-bit PDW record |
| `pdw_valid` | Output | 1 | Output valid strobe |

## Contact & Attribution

- **Author:** Vedika Deepak Bhagyawant (B.Tech Electronics Engineering, NIELIT Chhatrapati Sambhajinagar)
- **GitHub:** [@vedikabhagyawant03-maker](https://github.com/vedikabhagyawant03-maker)
- **Program:** FOSSEE Semester Long Internship (Autumn 2026), IIT Bombay
