# 4-bit to 8-bit Sign / Zero Extension Unit (`szext58`)

## Description

A combinational 4-bit to 8-bit Sign Extension / Zero Extension Unit controlled by a `mode` signal. When `mode = 1`, it replicates the input MSB (`data_in[3]`) into the upper 4 bits to preserve signed two's-complement value; when `mode = 0`, it pads the upper 4 bits with zeros for unsigned data.

- **Top-level Verilog module:** `extension_unit`
- **Inputs:** 5 bits
- **Outputs:** 8 bits
- **Type:** Combinational

## Block Diagram

![4-bit to 8-bit Sign / Zero Extension Unit Block Diagram](./szext58_block_diagram.svg)

## Port Summary

| Port | Direction | Description |
|---|---|---|
| `data_in[3:0]` | Input | 4-bit binary input data |
| `mode` | Input | 1 = Sign Extension, 0 = Zero Extension |
| `data_out[7:0]` | Output | 8-bit extended output data |

## Logic Summary

`data_out = mode ? {{4{data_in[3]}}, data_in} : {4'b0000, data_in};`

Example for `data_in = 1010`:
- Sign extend (`mode = 1`) → `11111010`
- Zero extend (`mode = 0`) → `00001010`

## Applications

- Immediate operand extension in microprocessors and microcontrollers
- Word-width alignment in Arithmetic Logic Units (ALUs)
- Signed/unsigned arithmetic in DSP and FPGA datapaths
- Instruction decoding in computer architecture

## Verification & Simulation

- **Verilog Testbench:** Passed all **12 tests** in the workspace testbench `tb_extension_unit.v` using Icarus Verilog (`iverilog`/`vvp`).
- **eSim / NgVeri Mixed-Signal Simulation:** Integrated via NgVeri with `adc_bridge_4` (`U2`), `adc_bridge_1` (`U3`), `dac_bridge_8` (`U4`), and `plot_v1` probes (`U5`–`U12`). Transient waveform observed over 200 µs with 0 V / 5 V logic levels.

## Folder Contents

- `eSim Test Circuit Project Files/` — KiCad schematic, NgSpice netlist, eSim project file, and simulation plot data
- `Verilog Files/` — Synthesizable Verilog RTL (`extension_unit.v`) and testbench (`tb_extension_unit.v`)
- `XSPICE Code Model Files/` — NgVeri-generated XSPICE/Verilator source and interface files (`cfunc.mod`, `ifspec.ifs`, `sim_main_extension_unit.*`, etc.)
- `szext58_block_diagram.svg` — Block diagram of the IP

## Contact / Author

- **Author:** Perumallapalli Yamini (B.Tech ECE, Rajiv Gandhi University of Knowledge Technologies, Nuzvid)
- **Internship:** eSim Autumn Semester Long Internship 2026 (FOSSEE, IIT Bombay)
- **Mentor:** Ms. Shanthi Priya K (FOSSEE Project, IIT Bombay)
