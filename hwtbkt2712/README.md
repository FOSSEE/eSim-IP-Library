# Hardware Token Bucket Rate Limiter (`hwtbkt2712`)

## Description

`hwtbkt2712` is a programmable hardware token bucket rate limiter with **27 input bits** and **12 output bits** for traffic policing and shaping. On an asynchronous active-high reset (`rst`), `token_count` is loaded with `bucket_capacity`.

On each clock edge:
- A refill timer counts up to `refill_interval - 1` (when `refill_interval != 0`) and adds one token if `token_count < bucket_capacity`.
- When `packet_req` is asserted, the packet is accepted (`packet_accept` pulses high and `packet_cost` tokens are deducted) if `token_count >= packet_cost`; otherwise `packet_reject` pulses high.
- Combinational status outputs indicate `bucket_full` (`token_count >= bucket_capacity`) and `bucket_empty` (`token_count == 0`).

## Block Diagram

![Block Diagram](./block_diagram.png)

## Pin Description

| Signal | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | Rising-edge clock |
| `rst` | Input | 1 | Asynchronous active-high reset (loads `bucket_capacity`) |
| `packet_req` | Input | 1 | Incoming packet admission request |
| `packet_cost` | Input | 8 | Number of tokens required for the requested packet |
| `bucket_capacity` | Input | 8 | Maximum token count / initial reset level |
| `refill_interval` | Input | 8 | Clock cycles between single-token refills (`0` disables refill) |
| `packet_accept` | Output | 1 | Single-cycle pulse when a packet request is accepted |
| `packet_reject` | Output | 1 | Single-cycle pulse when a packet request is rejected |
| `token_count` | Output | 8 | Current number of available tokens |
| `bucket_full` | Output | 1 | High when `token_count >= bucket_capacity` |
| `bucket_empty` | Output | 1 | High when `token_count == 0` |

## Folder Structure

- `eSim Test Circuit Project Files/` — KiCad/eSim schematic, netlist (`.cir`, `.cir.out`), analysis settings, and simulation plot data (`plot_data_v.txt`, `plot_data_i.txt`) for `hardware_token_bucket`
- `Verilog Files/` — Verilog RTL (`hardware_token_bucket.v`) and testbench (`tb_hardware_token_bucket.v`)
- `block_diagram.png` — Block diagram of the IP
