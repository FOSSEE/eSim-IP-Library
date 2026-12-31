# Hamming Window Coefficient Generator (`hamwgen318`)

## Description

`hamwgen318` is a synchronous 8-point Hamming window coefficient generator with **3 input bits** (`clk`, `rst`, `start`) and **18 output bits** (`coeff_out[15:0]`, `valid`, `done`). When `start` is asserted and `done` is low, the internal 3-bit counter steps from `0` to `7` and outputs the symmetric 16-bit Hamming window lookup table values:

`5243, 11555, 24641, 32442, 32442, 24641, 11555, 5243`

`valid` pulses high on each emitted coefficient, and `done` asserts after the 8th sample until `start` is deasserted. Reset (`rst`) is asynchronous and active-high.

## Block Diagram

![Block Diagram](./block_diagram.png)

## Pin Description

| Signal | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | Rising-edge clock |
| `rst` | Input | 1 | Asynchronous active-high reset |
| `start` | Input | 1 | Trigger input to emit an 8-coefficient Hamming window |
| `coeff_out` | Output | 16 | Current 16-bit Hamming window coefficient |
| `valid` | Output | 1 | High when `coeff_out` holds a valid coefficient |
| `done` | Output | 1 | Asserted after sample index `7` until `start` goes low |

## Folder Structure

- `eSim Test Circuit Project Files/` — KiCad/eSim schematic, netlist (`.cir`, `.cir.out`), analysis settings, and simulation plot data (`plot_data_v.txt`, `plot_data_i.txt`) for `hamming_window`
- `Verilog Files/` — Verilog RTL (`hamming_window_generator.v`) and testbench (`tb_hamming_window_generator.v`)
- `Waveforms/` — eSim simulation waveform capture
- `block_diagram.png` — Block diagram of the IP

## Simulation Waveform

![eSim Waveform](./Waveforms/hamming_window_project.png)
