# 4-Way Tree-PLRU Replacement Engine (`tplru466`)

## Description

`tplru466` implements a 4-way binary-tree Pseudo-LRU (Tree-PLRU) cache replacement policy engine with **6 input bits** and **6 output bits**. It maintains a 3-bit tree state register (`tree_state[2:0]`) updated on every cache hit/access (`access_valid` high) to point away from the accessed way (`access_way[1:0]`).

The victim decoder continuously outputs the candidate eviction way (`victim_way[1:0]`) derived from `tree_state`:
- `tree_state[2] == 0` → `victim_way = {1'b0, tree_state[1]}` (Way 0 or Way 1)
- `tree_state[2] == 1` → `victim_way = {1'b1, tree_state[0]}` (Way 2 or Way 3)

`victim_valid` follows `replace_valid`. Reset (`rst`) is asynchronous and active-high, clearing `tree_state` to `3'b000`.

## Block Diagram

![Block Diagram](./block_diagram.png)

## Pin Description

| Signal | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | Rising-edge clock |
| `rst` | Input | 1 | Asynchronous active-high reset |
| `access_valid` | Input | 1 | High when `access_way` is accessed |
| `access_way` | Input | 2 | Accessed cache way (`00`–`11`) |
| `replace_valid` | Input | 1 | Replacement request strobe |
| `victim_way` | Output | 2 | Selected victim cache way (`00`–`11`) |
| `victim_valid` | Output | 1 | Pass-through of `replace_valid` |
| `tree_state` | Output | 3 | Current 3-bit binary-tree PLRU state |

## Folder Structure

- `eSim Test Circuit Project Files/` — KiCad/eSim schematic, netlist (`.cir`, `.cir.out`), analysis settings, and simulation plot data (`plot_data_v.txt`, `plot_data_i.txt`) for `Tree_PLRU_Replacement_Engine`
- `Verilog Files/` — Verilog RTL (`tree_plru_4way.v`) and testbench (`tb_tree_plru_4way.v`)
- `block_diagram.png` — Block diagram of the IP
