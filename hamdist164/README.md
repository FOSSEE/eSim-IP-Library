# 8-bit Hamming Distance Calculator (`hamdist164`)

## Description

A combinational 8-bit Hamming Distance Calculator that counts the number of bit positions where two 8-bit binary words (`A` and `B`) differ. It performs a bitwise XOR followed by a population count (popcount) producing a 4-bit result from `0` to `8`.

- **Top-level Verilog module:** `hamming_distance`
- **Inputs:** 16 bits
- **Outputs:** 4 bits
- **Type:** Combinational

## Block Diagram

![8-bit Hamming Distance Calculator Block Diagram](./hamdist164_block_diagram.svg)

## Port Summary

| Port | Direction | Description |
|---|---|---|
| `A[7:0]` | Input | 8-bit first binary word |
| `B[7:0]` | Input | 8-bit second binary word |
| `HD[3:0]` | Output | 4-bit Hamming distance (0–8) |

## Logic Summary

- `xor_result = A ^ B`
- `HD = xor_result[0] + xor_result[1] + ... + xor_result[7]`

Example: `A = 10110110`, `B = 10011100` → `X = 00101010` → `HD = 3`.

## Applications

- Error detection and correction in communication receivers
- Binary data comparison and mismatch counting
- Cryptography and differential bit-change analysis
- Digital pattern recognition and matching

## Verification & Simulation

- **Verilog Testbench:** Passed all **65,536 exhaustive tests** (`256 × 256` input combinations) in Icarus Verilog (`iverilog`/`vvp`).
- **eSim / NgVeri Mixed-Signal Simulation:** Integrated via NgVeri with two `adc_bridge_8` input bridges (`U2`, `U3`), `dac_bridge_4` output bridge (`U4`), and `plot_v1` probes (`U5`–`U8`). Transient waveform observed over 200 µs with 0 V / 5 V logic levels.

## Folder Contents

- `eSim Test Circuit Project Files/` — KiCad schematic, NgSpice netlist, eSim project file, and simulation plot data
- `Verilog Files/` — Synthesizable Verilog RTL (`hamming_distance.v`) and testbench (`tb_hamming_distance.v`)
- `XSPICE Code Model Files/` — NgVeri-generated XSPICE/Verilator source and interface files (`cfunc.mod`, `ifspec.ifs`, `sim_main_hamming_distance.*`, etc.)
- `hamdist164_block_diagram.svg` — Block diagram of the IP

## Contact / Author

- **Author:** Perumallapalli Yamini (B.Tech ECE, Rajiv Gandhi University of Knowledge Technologies, Nuzvid)
- **Internship:** eSim Autumn Semester Long Internship 2026 (FOSSEE, IIT Bombay)
- **Mentor:** Ms. Shanthi Priya K (FOSSEE Project, IIT Bombay)
