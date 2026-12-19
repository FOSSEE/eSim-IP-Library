# Packet Framer (`pktfrm119`)

## Description

`pktfrm119` is a 4-state FSM-based byte packet framer with **11 input bits** (`clk`, `rst`, `enable`, `data_in[7:0]`) and **9 output bits** (`framed_data[7:0]`, `valid`). When `enable` is asserted in `IDLE`, it generates a 3-cycle framed sequence:

1. `SOF` — outputs Start-of-Frame delimiter `8'hFE` (`valid = 1`)
2. `DATA` — passes `data_in[7:0]` (`valid = 1`)
3. `EOF` — outputs End-of-Frame delimiter `8'hFF` (`valid = 1`)

After `EOF`, the FSM returns to `IDLE` (`framed_data = 8'h00`, `valid = 0`). Reset (`rst`) is asynchronous and active-high.

## Block Diagram

![Block Diagram](./block_diagram.png)

## Pin Description

| Signal | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | Rising-edge clock |
| `rst` | Input | 1 | Asynchronous active-high reset |
| `enable` | Input | 1 | Starts a frame transmission sequence from `IDLE` |
| `data_in` | Input | 8 | Payload byte transmitted during the `DATA` state |
| `framed_data` | Output | 8 | Framed output byte (`0x00`, `0xFE`, `data_in`, or `0xFF`) |
| `valid` | Output | 1 | High during `SOF`, `DATA`, and `EOF` states |

## Folder Structure

- `eSim Test Circuit Project Files/` — KiCad/eSim schematic, netlist (`.cir`, `.cir.out`), analysis settings, and simulation plot data (`plot_data_v.txt`, `plot_data_i.txt`) for `packet_framer`
- `Verilog Files/` — Verilog RTL (`packet_framer.v`) and testbench (`tb_packet_framer.v`)
- `block_diagram.png` — Block diagram of the IP
