# sent3041 — SENT Fast-Channel Transmitter and Receiver

## Description

A synthesizable Verilog implementation of an SAE J2716 Single Edge Nibble Transmission (SENT) fast-channel loopback system (`sent2_top`), combining a pulse-interval encoder (`sent2_tx`), a rising/falling-edge interval decoder with tolerance checking (`sent2_rx`), an SAE J2716 CRC-4 calculator (`sent2_crc4`), and an autonomous 3-vector sequence generator (`sent2_sequence_generator`) for FOSSEE eSim 2.6 mixed-signal simulation.

## Features

- Fast-channel SENT frame encoding (`sent2_tx`, defaults `TICK_CLKS = 10`, `LOW_TICKS = 5`, `PAUSE_TICKS = 20`): `56`-tick calibration/sync pulse, `4`-bit Status nibble, six `4`-bit Data nibbles (`24`-bit payload, MS-nibble first), `4`-bit CRC nibble, and Pause pulse.
- Nibble encoding/decoding using `12 + nibble_value` ticks (`12` to `27` ticks).
- 4-bit CRC engine (`sent2_crc4`) using polynomial $x^4 + x^3 + x^2 + 1$ (`4'hD`), initial seed `4'h5`, and an appended final zero nibble per the 2010+ recommended method.
- Receiver (`sent2_rx`) with two-stage input synchronizer (`sent_d1`, `sent_d2`), clock-to-tick rounding, jitter tolerance window (`TOLERANCE_CLKS = 2`), sync validation (`55`–`57` ticks), and `timing_error` / `crc_ok` / `sync_detected` flags.
- Autonomous `sent2_sequence_generator` cycling across three 24-bit payloads (`24'h2A9C63`, `24'h1357B9`, `24'hF0A5C3`) triggered by `data_valid`.

## Architecture

```mermaid
flowchart LR
    SEQ["sent2_sequence_generator (U5)"] -->|"sensor_data_out[23:0]"| TX["sent2_tx (inside sent2_top)"]
    STATUS["status_in[3:0]"] --> TX
    TX -->|"data_in[23:0]"| CRC_TX["sent2_crc4 (TX)"]
    CRC_TX -->|"crc_out[3:0]"| TX
    TX -->|"sent_line"| RX["sent2_rx (inside sent2_top)"]
    RX -->|"data_work[23:0]"| CRC_RX["sent2_crc4 (RX)"]
    CRC_RX -->|"calculated_crc[3:0]"| RX
    RX -->|"decoded_data[23:0], decoded_status[3:0], transmitted_crc / received_crc, data_valid, crc_ok, sync_detected, timing_error"| OUT["Decoded & Validation Outputs"]
    OUT -->|"data_valid feedback"| SEQ
```


## Interface Bit Count (30 Input, 41 Output)

The numeric suffix (`sent3041`) counts **30 input bits** and **41 output bits** on `sent2_top` (`sent2_top` + `sent2_sequence_generator` in eSim schematic):

- **Inputs (30 bits):** `clk`, `reset`, `status_in[3:0]`, `sensor_data_in[23:0]`
- **Outputs (41 bits):** `sent_line`, `decoded_status[3:0]`, `decoded_data[23:0]`, `transmitted_crc[3:0]`, `received_crc[3:0]`, `data_valid`, `crc_ok`, `timing_error`, `sync_detected`

## Project Contents

- `Verilog_Files/`: Synthesizable Verilog RTL modules (`Verilog_Files/sent2_top.v`, `Verilog_Files/rtl/sent2_tx.v`, `Verilog_Files/rtl/sent2_rx.v`, `Verilog_Files/rtl/sent2_crc4.v`, `Verilog_Files/rtl/sent2_sequence_generator.v`).
- `Verilog_Files/tb/`: Verification testbench harness (`Verilog_Files/tb/sent2_tb.v`, `Verilog_Files/tb/sent2_sequence_tb.v`).
- `eSim_Project_Files/SENT2_prototype/`: eSim 2.6 project, KiCad schematic, netlists, and simulation settings (`SENT2_prototype.proj`, `SENT2_prototype.kicad_sch`, `SENT2_prototype.cir`, `SENT2_prototype.cir.out`, `SENT2_prototype.net`, `SENT2_prototype`, `analysis`, `SENT2_prototype_Previous_Values.xml`, `.spiceinit`). Original module and schematic filenames are preserved unmodified so the `.cir.out` netlists and schematics open consistently.
- `waveforms/`: Original schematic capture and Ngspice simulation waveform PNGs (`schematic.png`, `waveform 1.png`, `waveform 2.png`, `waveform 3.png`, `waveform 4.png`, `waveform 5.png`).

## Verification

- **RTL testbenches (source present in original workspace):** `sent2_tb.v` checks 10 scenarios (reset initialization, 3-frame progression across `24'h2A9C63`, `24'h1357B9`, and boundary `24'hF0A5C3`, standard tick intervals, CRC-4 matching, 8-tick invalid interval fault injection setting `timing_error`, and mid-symbol reset recovery) alongside `sent2_sequence_tb.v`; no separate standalone testbench `.log` file was archived on disk.
- **Mixed-signal eSim/Ngspice simulation (`10 ms`, `50 MHz` simulated clock equivalents via `TICK_CLKS = 10`):** Captured in `waveforms/waveform 1.png`–`waveform 5.png`, demonstrating `/sent_out` pulse modulation, regular `/sync_ok` and `/data_valid` pulses, `/crc_ok` asserting HIGH upon CRC match (`transmitted_crc` vs. `received_crc`), `/timing_error` staying at `0 V`, and multi-frame updates on `/decoded_data00`–`04`.

## Limitations

- Implements the fast channel only; does not support slow/enhanced serial messaging channels, Short PWM Code (SPC) triggering, or multi-transmitter arbitration.
- CRC-4 is computed over the six data nibbles and appended `4'h0` nibble (status nibble is transmitted outside the CRC calculation).
- `sent2_top.v` leaves `frame_active` and `measured_ticks_debug` internal, and the eSim schematic probes `decoded_data[4:0]` along with status/CRC flags.
- `eSim_Project_Files/SENT2_prototype/.spiceinit` references an absolute local `sent2.cm` path (`C:/Users/Lenovo/eSim-Workspace/SENT2_prototype/MODELC~1/sent2.cm`) and `SENT2_prototype.kicad_sch` includes an `eSim_PSpice:VDC_PSPICE` source; rebuild the NgVeri models locally and adjust `.spiceinit` when running on another machine.
