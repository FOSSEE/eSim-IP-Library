# 8-bit Gray-to-Binary Converter (`g2b88`)

## Description

A combinational 8-bit Gray-to-Binary code converter that converts an 8-bit reflected binary (Gray code) input into its equivalent standard 8-bit binary representation using a cascade of XOR operations from MSB to LSB.

- **Top-level Verilog module:** `gray_to_binary`
- **Inputs:** 8 bits
- **Outputs:** 8 bits
- **Type:** Combinational

## Block Diagram

![8-bit Gray-to-Binary Converter Block Diagram](./g2b88_block_diagram.svg)

## Port Summary

| Port | Direction | Description |
|---|---|---|
| `G[7:0]` | Input | 8-bit Gray code input |
| `B[7:0]` | Output | 8-bit binary output |

## Logic Summary

- `B[7] = G[7]`
- `B[i] = B[i+1] ^ G[i]` for `i = 6` down to `0`

Examples: `00000011 → 00000010`, `01100000 → 01000000`.

## Applications

- Rotary encoder position decoding
- Flash/pipeline ADC output conversion
- Clock-domain crossing (CDC) pointer synchronization
- Digital control and FPGA-based interfacing systems

## Verification & Simulation

- **Verilog Testbench:** Passed all **256 exhaustive tests** (`0` to `255`) in Icarus Verilog (`iverilog`/`vvp`).
- **eSim / NgVeri Mixed-Signal Simulation:** Integrated via NgVeri with `adc_bridge_8` (`U2`), `dac_bridge_8` (`U3`), and `plot_v1` probes (`U4`–`U11`). Transient waveform observed over 200 µs with 0 V / 5 V logic levels.

## Folder Contents

- `eSim Test Circuit Project Files/` — KiCad schematic, NgSpice netlist, eSim project file, and simulation plot data
- `Verilog Files/` — Synthesizable Verilog RTL (`gray_to_binary.v`) and testbench (`tb_gray_to_binary.v`)
- `XSPICE Code Model Files/` — NgVeri-generated XSPICE/Verilator source and interface files (`cfunc.mod`, `ifspec.ifs`, `sim_main_gray_to_binary.*`, etc.)
- `g2b88_block_diagram.svg` — Block diagram of the IP

## Contact / Author

- **Author:** Perumallapalli Yamini (B.Tech ECE, Rajiv Gandhi University of Knowledge Technologies, Nuzvid)
- **Internship:** eSim Autumn Semester Long Internship 2026 (FOSSEE, IIT Bombay)
- **Mentor:** Ms. Shanthi Priya K (FOSSEE Project, IIT Bombay)
