# 3-Tap Median Filter (`medflt108`)

## Description

`medflt108` is a synchronous 8-bit 3-tap median filter with **10 input bits** (`clk`, `rst`, `data_in[7:0]`) and **8 output bits** (`data_out[7:0]`). It shifts each incoming sample through a 3-stage pipeline (`reg_c`, `reg_b`, `reg_a`), computes the middle value of the three samples using combinational comparison logic, and registers the result onto `data_out`. This sliding-window filter suppresses isolated single-sample spikes (impulse noise) while preserving edges. Reset (`rst`) is asynchronous and active-high.

## Block Diagram

![Block Diagram](./block_diagram.png)

## Pin Description

| Signal | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | Rising-edge clock |
| `rst` | Input | 1 | Asynchronous active-high reset |
| `data_in` | Input | 8 | Incoming unsigned 8-bit sample |
| `data_out` | Output | 8 | Filtered median output of the 3 most recent samples |

## Folder Structure

- `eSim Test Circuit Project Files/` — KiCad/eSim schematic, netlist (`.cir`, `.cir.out`), analysis settings, and simulation plot data (`plot_data_v.txt`, `plot_data_i.txt`) for `median_filter_3`
- `Verilog Files/` — Verilog RTL (`median_filter_3.v`) and testbench (`tb_median_filter_3.v`)
- `Waveforms/` — eSim simulation waveform captures
- `block_diagram.png` — Block diagram of the IP

## Simulation Waveforms

![Median Filter Waveform 1](./Waveforms/median_filter_3.png)

![Median Filter Waveform 2](./Waveforms/median_filter_real.png)

![Simplified Median Waveform](./Waveforms/simplified_median.png)
