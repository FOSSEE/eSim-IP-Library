# 8-bit Leading Zero Detector (LZD) (`lzd85`)

## Description

A combinational 8-bit Leading Zero Detector (LZD) that counts the number of consecutive `0` bits starting from the Most Significant Bit (`A[7]`) down to the first `1` bit. It outputs a 4-bit `count` (ranging from `0` to `8`) and a `valid` flag indicating whether the input is non-zero.

- **Top-level Verilog module:** `leading_zero_detector`
- **Inputs:** 8 bits
- **Outputs:** 5 bits
- **Type:** Combinational

## Block Diagram

![8-bit Leading Zero Detector (LZD) Block Diagram](./lzd85_block_diagram.svg)

## Port Summary

| Port | Direction | Description |
|---|---|---|
| `A[7:0]` | Input | 8-bit binary input word |
| `count[3:0]` | Output | 4-bit count of leading zeros (0–8) |
| `valid` | Output | 1 if at least one input bit is 1, else 0 |

## Logic Summary

- Scans `A[7]` down to `A[0]` with priority `if / else if` logic.
- Returns `count = 0..7` and `valid = 1` for the highest set bit.
- When `A == 8'b00000000`, outputs `count = 4'd8` and `valid = 1'b0`.

## Applications

- Mantissa normalization in floating-point arithmetic units
- Binary data normalization in DSP systems
- Processor datapaths and bit-manipulation instructions
- Data compression and run-length encoding

## Verification & Simulation

- **Verilog Testbench:** Passed all **12 tests** (all single-bit positions, all-zero, all-one, and mixed patterns) in Icarus Verilog (`iverilog`/`vvp`).
- **eSim / NgVeri Mixed-Signal Simulation:** Integrated via NgVeri in eSim 2.6 with `adc_bridge_8` (`U2`), `dac_bridge_4` (`U3`), `dac_bridge_1` (`U4`), and `plot_v1` probes (`U5`–`U9`). Transient waveform observed over 200 µs.

## Folder Contents

- `eSim Test Circuit Project Files/` — KiCad schematic, NgSpice netlist, eSim project file, and simulation plot data
- `Verilog Files/` — Synthesizable Verilog RTL (`leading_zero_detector.v`) and testbench (`tb_leading_zero_detector.v`)
- `XSPICE Code Model Files/` — NgVeri-generated XSPICE/Verilator source and interface files (`cfunc.mod`, `ifspec.ifs`, `sim_main_leading_zero_detector.*`, etc.)
- `lzd85_block_diagram.svg` — Block diagram of the IP

## Contact / Author

- **Author:** Perumallapalli Yamini (B.Tech ECE, Rajiv Gandhi University of Knowledge Technologies, Nuzvid)
- **Internship:** eSim Autumn Semester Long Internship 2026 (FOSSEE, IIT Bombay)
- **Mentor:** Ms. Shanthi Priya K (FOSSEE Project, IIT Bombay)
