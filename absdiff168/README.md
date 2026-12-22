# 8-bit Absolute Difference Unit (ADU) (`absdiff168`)

## Description

A combinational 8-bit Absolute Difference Unit (ADU) that computes the unsigned magnitude difference `|A - B|` between two 8-bit operands. It compares `A` and `B` and selects the non-negative subtraction result regardless of operand order.

- **Top-level Verilog module:** `absolute_difference`
- **Inputs:** 16 bits
- **Outputs:** 8 bits
- **Type:** Combinational

## Block Diagram

![8-bit Absolute Difference Unit (ADU) Block Diagram](./absdiff168_block_diagram.svg)

## Port Summary

| Port | Direction | Description |
|---|---|---|
| `A[7:0]` | Input | 8-bit unsigned first operand |
| `B[7:0]` | Input | 8-bit unsigned second operand |
| `DIFF[7:0]` | Output | 8-bit non-negative absolute difference |A - B| |

## Logic Summary

`DIFF = (A >= B) ? (A - B) : (B - A);`

Examples: `A=10, B=6 → 4`; `A=6, B=10 → 4`; `A=5, B=5 → 0`.

## Applications

- Image processing and pixel/SAD (Sum of Absolute Differences) computation
- Signal-to-reference error measurement
- Digital distance and motion estimation units
- Arithmetic Logic Units (ALUs)

## Verification & Simulation

- **Verilog Testbench:** Passed all **12 tests** (`A > B`, `B > A`, equal, zero, and boundary values) in Icarus Verilog (`iverilog`/`vvp`).
- **eSim / NgVeri Mixed-Signal Simulation:** Integrated via NgVeri with two `adc_bridge_8` input bridges (`U2`, `U3`), `dac_bridge_8` output bridge (`U4`), and `plot_v1` probes (`U5`–`U12`). Transient waveform observed over 200 µs with 0 V / 5 V logic levels.

## Folder Contents

- `eSim Test Circuit Project Files/` — KiCad schematic, NgSpice netlist, eSim project file, and simulation plot data
- `Verilog Files/` — Synthesizable Verilog RTL (`absolute_difference.v`) and testbench (`tb_absolute_difference.v`)
- `XSPICE Code Model Files/` — NgVeri-generated XSPICE/Verilator source and interface files (`cfunc.mod`, `ifspec.ifs`, `sim_main_absolute_difference.*`, etc.)
- `absdiff168_block_diagram.svg` — Block diagram of the IP

## Contact / Author

- **Author:** Perumallapalli Yamini (B.Tech ECE, Rajiv Gandhi University of Knowledge Technologies, Nuzvid)
- **Internship:** eSim Autumn Semester Long Internship 2026 (FOSSEE, IIT Bombay)
- **Mentor:** Ms. Shanthi Priya K (FOSSEE Project, IIT Bombay)
