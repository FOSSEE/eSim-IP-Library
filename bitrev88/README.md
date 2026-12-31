# 8-bit Bit-Reversal Unit (`bitrev88`)

## Description

A combinational 8-bit Bit-Reversal Unit that reverses the bit ordering of an input binary word so that the MSB becomes the LSB and vice versa. Implemented using direct Verilog concatenation with zero arithmetic overhead and no clock required.

- **Top-level Verilog module:** `bit_reversal`
- **Inputs:** 8 bits
- **Outputs:** 8 bits
- **Type:** Combinational

## Block Diagram

![8-bit Bit-Reversal Unit Block Diagram](./bitrev88_block_diagram.svg)

## Port Summary

| Port | Direction | Description |
|---|---|---|
| `A[7:0]` | Input | 8-bit binary input word |
| `Y[7:0]` | Output | 8-bit bit-reversed output word |

## Logic Summary

`Y = {A[0], A[1], A[2], A[3], A[4], A[5], A[6], A[7]}`

Example: `10110010` → `01001101`.

## Applications

- Fast Fourier Transform (FFT) bit-reversed addressing
- Digital Signal Processing (DSP) data reordering
- Communication systems and packet/bit permutation
- Memory address generation in FFT-based architectures

## Verification & Simulation

- **Verilog Testbench:** Passed all **7 directed tests** in the workspace testbench `tb_bit_reversal.v` using Icarus Verilog (`iverilog`/`vvp`).
- **eSim / NgVeri Mixed-Signal Simulation:** Integrated via NgVeri with `adc_bridge_8` (`U2`), `dac_bridge_8` (`U3`), and `plot_v1` probes (`U4`–`U11`). Transient waveform observed over 200 µs with 0 V / 5 V logic levels.

## Folder Contents

- `eSim Test Circuit Project Files/` — KiCad schematic, NgSpice netlist, eSim project file, and simulation plot data
- `Verilog Files/` — Synthesizable Verilog RTL (`bit_reversal.v`) and testbench (`tb_bit_reversal.v`)
- `XSPICE Code Model Files/` — NgVeri-generated XSPICE/Verilator source and interface files (`cfunc.mod`, `ifspec.ifs`, `sim_main_bit_reversal.*`, etc.)
- `bitrev88_block_diagram.svg` — Block diagram of the IP

## Contact / Author

- **Author:** Perumallapalli Yamini (B.Tech ECE, Rajiv Gandhi University of Knowledge Technologies, Nuzvid)
- **Internship:** eSim Autumn Semester Long Internship 2026 (FOSSEE, IIT Bombay)
- **Mentor:** Ms. Shanthi Priya K (FOSSEE Project, IIT Bombay)
