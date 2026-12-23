# dmx1623 — DMX512 Transmitter and Receiver

## Description

A synthesizable Verilog DMX512 lighting control protocol IP (`DMX512_Transmitter_Receiver_IP`, `dmx512_tx`, `dmx512_rx`) integrated for FOSSEE eSim 2.6 mixed-signal co-simulation via NgVeri. It implements an 8-channel DMX512 packet framer (`100 us` BREAK, `12 us` Mark-After-Break, `8'h00` Start Code, and eight `250 kbps` 8N2 serial slots) paired with a synchronized break-detecting receiver.

## Features

- Synthesizable TX (`dmx512_tx`) and RX (`dmx512_rx`) cores parameterized for `CLK_HZ = 50_000_000`, `BAUD_RATE = 250_000` (`4 us`/bit, 8N2 11-bit frame), and `NUM_CHANNELS = 8`.
- Transmitter generates `TX_BREAK_US = 100` (`5,000` cycles) active-low BREAK, `TX_MAB_US = 12` (`600` cycles) Mark-After-Break, Start Code `8'h00`, and 8 channel bytes from an internal RAM initialized on reset to `{8'hA5, 8'hFF, 8'h55, 8'hAA, 8'h01, 8'h80, 8'h7E, 8'hC3}` (writable via `wr_en`, `data_addr[2:0]`, `data_in[7:0]` while idle).
- Receiver includes a two-stage input synchronizer + edge detector and an 8-state FSM verifying `RX_MIN_BREAK_US = 88`, `RX_MIN_MAB_US = 8`, start bit low, two stop bits high, and null Start Code (`8'h00`).
- Outputs per-slot `rx_data[7:0]`, `rx_channel_index[7:0]`, 1-cycle `rx_data_valid`, end-of-packet `rx_frame_valid`, `rx_break_detected`, and framing/start-code `rx_error`.

## Architecture

```mermaid
flowchart LR
    HOST["clk, reset, tx_start, wr_en, data_addr[2:0], data_in[7:0]"] --> TX["dmx512_tx (U2)"]
    TX -->|"ch_ram[0..7] + 0x00 Start Code"| SER["tx_serial (250 kbps 8N2, 100us BREAK, 12us MAB)"]
    TX -->|"tx_busy, tx_done"| TXSTAT["TX Status"]
    SER -->|"rx_serial"| RX["dmx512_rx (U1)"]
    RX -->|"2-FF Sync + BREAK/MAB/8N2 FSM"| OUT["rx_data[7:0], rx_channel_index[7:0], rx_data_valid, rx_frame_valid, rx_break_detected, rx_error"]
```


## Interface Bit Count (16 Input, 23 Output)

The numeric suffix (`dmx1623`) counts **16 input bits** and **23 output bits** on `DMX512_Transmitter_Receiver_IP` (`dmx512_tx` + `dmx512_rx` in eSim schematic):

- **Inputs (16 bits):** `clk`, `reset`, `tx_start`, `tx_wr_en`, `tx_data_addr[2:0]`, `tx_data_in[7:0]`, `rx_serial`
- **Outputs (23 bits):** `tx_serial`, `tx_busy`, `tx_done`, `rx_data[7:0]`, `rx_channel_index[7:0]`, `rx_data_valid`, `rx_frame_valid`, `rx_break_detected`, `rx_error`

## Project Contents

- `Verilog_Files/`: Synthesizable Verilog RTL modules (`Verilog_Files/DMX512_Transmitter_Receiver_IP.v`, `Verilog_Files/rtl/dmx512_tx.v`, `Verilog_Files/rtl/dmx512_rx.v`).
- `Verilog_Files/tb/`: Verification testbench harness (`Verilog_Files/tb/tb_dmx512_tx.v`, `Verilog_Files/tb/tb_dmx512_rx.v`, `Verilog_Files/tb/tb_dmx512_loopback.v`).
- `eSim_Project_Files/DMX512/`: eSim 2.6 project, KiCad schematic, netlists, and simulation settings (`DMX512.proj`, `DMX512.kicad_sch`, `DMX512.cir`, `DMX512.cir.out`, `DMX512.net`, `DMX512`, `analysis`). Original module and schematic filenames are preserved unmodified so the `.cir.out` netlists and schematics open consistently.
- `XSPICE_Code_Model_Files/`: Non-binary NgVeri C/IFS integration sources (`dmx512_tx/` and `dmx512_rx/`).
- `waveforms/`: Original schematic capture and Ngspice simulation waveform PNGs (`Decoded Parallel Data Bus Outputs across 8 DMX Channels.png`, `DMX512 Transmitter State & Control Timing.png`, `dmx512_simulation_result.png`, `Physical Layer Timing Analysis.png`, `Receiver Frame Validation and Error Monitoring.png`, `schematics png.png`).

## Verification

- **RTL testbenches (documented in original workspace summary; Icarus Verilog `vvp` runs):**
  - `tb_dmx512_tx.v`: `31` checks passed, `0` errors (reset defaults, BREAK/MAB widths, Start Code `0x00`, all 8 channels).
  - `tb_dmx512_rx.v`: `21` checks passed, `0` errors (valid packet reception, non-zero Start Code `0x55` rejection, `50 us < 88 us` undersized BREAK rejection, stop-bit error detection, error recovery, and consecutive streaming).
  - `tb_dmx512_loopback.v`: `30` checks passed, `0` errors across two 8-channel loopback packets.
- **Mixed-signal eSim/Ngspice simulation (`600 us` transient at `50 MHz` clock):** Captured in `waveforms/`, confirming `100.0 us` BREAK (`rx_break_detected0` asserting after `~88 us`), `12.0 us` MAB, Start Code `0x00`, all 8 decoded channel payloads (`0xA5` through `0xC3`) on `rx_data0`–`rx_data7`, `rx_frame_valid0` completion pulse at Channel 7, `tx_done`, and `rx_error0 = 0`.

## Limitations

- Implements an 8-channel universe subset (`NUM_CHANNELS = 8`, 3-bit `data_addr[2:0]`) rather than a full 512-slot DMX512 frame.
- Accepts only null Start Code `8'h00`; alternate Start Codes and RDM transactions are rejected with `rx_error`.
- In `eSim_Project_Files/DMX512/DMX512.kicad_sch`, transmitter write inputs (`wr_en0`, `data_addr[2:0]`, `data_in[7:0]`) are tied low via `U8` (transmitting only the reset RAM defaults) and `rx_channel_index[7:0]` is left unconnected.
- Logic-level serial loopback only (`0–5 V` through eSim bridges); physical RS-485 differential transceiver hardware was not tested.
