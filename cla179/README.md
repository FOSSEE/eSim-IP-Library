# 8-bit Carry Lookahead Adder (CLA) (`cla179`)

## Description

A high-speed combinational 8-bit Carry Lookahead Adder (CLA) built with two 4-bit groups using bit-level generate (`G`) / propagate (`P`) and group generate (`GG`) / group propagate (`PG`) logic. By computing carries in parallel, it reduces carry propagation delay compared to a ripple-carry adder.

- **Top-level Verilog module:** `cla_8bit`
- **Inputs:** 17 bits
- **Outputs:** 9 bits
- **Type:** Combinational

## Block Diagram

![8-bit Carry Lookahead Adder (CLA) Block Diagram](./cla179_block_diagram.svg)

## Port Summary

| Port | Direction | Description |
|---|---|---|
| `A[7:0]` | Input | 8-bit first operand |
| `B[7:0]` | Input | 8-bit second operand |
| `Cin` | Input | 1-bit carry input |
| `SUM[7:0]` | Output | 8-bit sum output |
| `Cout` | Output | 1-bit carry output |

## Logic Summary

- `P = A ^ B`, `G = A & B`, `C[0] = Cin`
- Lower group (bits 0–3) computes `GG[0]`, `PG[0]`, `C4 = GG[0] | (PG[0] & Cin)`, and `C[1..3]`
- Upper group (bits 4–7) computes `GG[1]`, `PG[1]`, `C[5..7]`, and `C[8] = GG[1] | (PG[1] & C[4])`
- `SUM = P ^ C[7:0]`, `Cout = C[8]`

## Applications

- Arithmetic Logic Units (ALUs) in microprocessors
- High-speed DSP filters and signal processing
- Partial-product addition in multiplier architectures
- Embedded systems and parallel GPU arithmetic

## Verification & Simulation

- **Verilog Testbench:** Passed all **1,005 tests** (5 corner cases + 1,000 random vectors) in Icarus Verilog (`iverilog`/`vvp`).
- **eSim / NgVeri Mixed-Signal Simulation:** Integrated via NgVeri with `adc_bridge_8` (`U2`, `U3`), `adc_bridge_1` (`U4`), `dac_bridge_8` (`U5`), `dac_bridge_1` (`U6`), and `plot_v1` probes (`U7`–`U15`). Transient waveform observed over 200 µs with 0 V / 5 V logic levels.

## Folder Contents

- `eSim Test Circuit Project Files/` — KiCad schematic, NgSpice netlist, eSim project file, and simulation plot data
- `Verilog Files/` — Synthesizable Verilog RTL (`cla_8bit.v`) and testbench (`tb_cla_8bit.v`)
- `XSPICE Code Model Files/` — NgVeri-generated XSPICE/Verilator source and interface files (`cfunc.mod`, `ifspec.ifs`, `sim_main_cla_8bit.*`, etc.)
- `cla179_block_diagram.svg` — Block diagram of the IP

## Contact / Author

- **Author:** Perumallapalli Yamini (B.Tech ECE, Rajiv Gandhi University of Knowledge Technologies, Nuzvid)
- **Internship:** eSim Autumn Semester Long Internship 2026 (FOSSEE, IIT Bombay)
- **Mentor:** Ms. Shanthi Priya K (FOSSEE Project, IIT Bombay)
