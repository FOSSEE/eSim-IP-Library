# 8-Entry Hardware Priority Queue (`hwpriq1615`)

## Description

`hwpriq1615` is an 8-entry synchronous hardware priority queue with **16 input bits** and **15 output bits**. Each entry stores an 8-bit payload (`data_mem`), a 4-bit priority (`priority_mem`), a 3-bit relative age (`age_mem`), and a valid bit (`valid_mem`).

Combinational arbitration continuously exposes the highest-priority valid entry on `data_out` and `priority_out`, breaking priority ties in FIFO order (smallest `age_mem` wins). Simultaneous `enqueue` and `dequeue` operations are supported, including when the queue is full (the incoming entry reuses the popped `winner_index` slot). Reset (`rst`) is asynchronous and active-high.

## Block Diagram

![Block Diagram](./block_diagram.png)

## Pin Description

| Signal | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | Rising-edge clock |
| `rst` | Input | 1 | Asynchronous active-high reset |
| `enqueue` | Input | 1 | Request to insert `data_in` / `priority_in` |
| `dequeue` | Input | 1 | Request to remove the highest-priority entry |
| `data_in` | Input | 8 | Payload data to enqueue |
| `priority_in` | Input | 4 | Priority value (higher value = higher priority) |
| `data_out` | Output | 8 | Data of the current highest-priority entry |
| `priority_out` | Output | 4 | Priority of the current highest-priority entry |
| `full` | Output | 1 | High when all 8 entries are occupied |
| `empty` | Output | 1 | High when no valid entries are present |
| `valid` | Output | 1 | High when `data_out` and `priority_out` are valid (`!empty`) |

## Folder Structure

- `eSim Test Circuit Project Files/` — KiCad/eSim schematic, netlist (`.cir`, `.cir.out`), analysis settings, and simulation plot data (`plot_data_v.txt`, `plot_data_i.txt`) for `hardware_priority_queue`
- `Verilog Files/` — Verilog RTL (`hardware_priority_queue.v`) and testbench (`tb_hardware_priority_queue.v`)
- `block_diagram.png` — Block diagram of the IP
