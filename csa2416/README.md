# 8-bit Carry Save Adder (CSA) (`csa2416`)

## Description

A combinational 8-bit Carry Save Adder (CSA) that accepts three 8-bit binary operands (`A`, `B`, `C`) and produces an 8-bit `SUM` vector and an 8-bit `CARRY` vector independently without intermediate carry propagation. This enables high-speed multi-operand addition in multipliers, MAC units, and DSP datapaths.

- **Top-level Verilog module:** `csa`
- **Inputs:** 24 bits
- **Outputs:** 16 bits
- **Type:** Combinational

## Block Diagram

![8-bit Carry Save Adder (CSA) Block Diagram](./csa2416_block_diagram.svg)

## Port Summary

| Port | Direction | Description |
|---|---|---|
| `A[7:0]` | Input | 8-bit first operand |
| `B[7:0]` | Input | 8-bit second operand |
| `C[7:0]` | Input | 8-bit third operand |
| `SUM[7:0]` | Output | 8-bit bitwise sum vector |
| `CARRY[7:0]` | Output | 8-bit bitwise carry vector |

## Logic Summary

For each bit position `i` (`0` to `7`):
- `SUM[i] = A[i] ^ B[i] ^ C[i]`
- `CARRY[i] = (A[i] & B[i]) | (B[i] & C[i]) | (A[i] & C[i])`

The final arithmetic sum can be obtained externally as `SUM + (CARRY << 1)`.

## Applications

- Multi-operand binary addition in arithmetic datapaths
- Partial-product reduction in array and tree multipliers
- Multiply-Accumulate (MAC) units in DSP processors
- FIR filters and parallel arithmetic in GPUs

## Verification & Simulation

- **Verilog Testbench:** Passed all **44 tests** (4 predefined corner cases + 40 random vectors) in Icarus Verilog (`iverilog`/`vvp`).
- **eSim / NgVeri Mixed-Signal Simulation:** Integrated via NgVeri with three `adc_bridge_8` input bridges (`U2`, `U3`, `U4`), two `dac_bridge_8` output bridges (`U5`, `U6`), pulse/DC analog stimulus sources (`V1`–`V5`), and `plot_v1` probes (`U7`–`U14`). Transient waveform observed over ~320 µs with 0 V / 5 V logic levels.

## Folder Contents

- `eSim Test Circuit Project Files/` — KiCad schematic, NgSpice netlist, eSim project file, and simulation plot data
- `Verilog Files/` — Synthesizable Verilog RTL (`csa.v`) and testbench (`tb_csa.v`)
- `XSPICE Code Model Files/` — NgVeri-generated XSPICE/Verilator source and interface files (`cfunc.mod`, `ifspec.ifs`, `sim_main_csa.*`, etc.)
- `csa2416_block_diagram.svg` — Block diagram of the IP

## Contact / Author

- **Author:** Perumallapalli Yamini (B.Tech ECE, Rajiv Gandhi University of Knowledge Technologies, Nuzvid)
- **Internship:** eSim Autumn Semester Long Internship 2026 (FOSSEE, IIT Bombay)
- **Mentor:** Ms. Shanthi Priya K (FOSSEE Project, IIT Bombay)
