# tcamctrl73 - 16x8 TCAM Controller

## Description

This IP implements a 16-entry x 8-bit Ternary Content-Addressable Memory (TCAM) controller supporting per-bit don't-care masking (`WrMask`), single-cycle parallel lookup, and lowest-index priority encoding.

## Block Diagram

![tcamctrl73 Block Diagram](tcamctrl73_block_diagram.png)

## Interface

### Inputs
- `Clk (1-bit)`
- `Rst_n (1-bit)`
- `WrEn (1-bit)`
- `WrAddr[3:0]`
- `WrData[7:0]`
- `WrMask[7:0]`
- `SearchKey[7:0]`

### Outputs
- `Hit (1-bit)`
- `HitAddr[3:0]`
- `HitVec[15:0]`

## Working Principle

When `WrEn = 1`, pattern and mask bytes are written synchronously to `WrAddr`. When `WrEn = 0`, all 16 entries evaluate `((SearchKey ^ data[i]) & ~mask[i]) == 0` in parallel, and a priority encoder outputs the lowest matching entry index on `HitAddr` alongside `Hit` and `HitVec`.

## Verification & Simulation

Verified across 8 scenarios in `tb_tcam_controller.v` and simulated in eSim (`tcam.kicad_sch`) writing masked patterns via PWL sources and confirming single-cycle hit resolution.

## Files Included

- `Verilog Files/`: Synthesizable Verilog HDL source and testbench files.
- `eSim Test Circuit Project Files/`: KiCad schematic, eSim project file, SPICE netlists, and simulation outputs.
- `tcamctrl73_block_diagram.png`: Block diagram of the IP core.

## Author & Contact

- **Author:** Hema Chandu (GitHub: [hemachandu9](https://github.com/hemachandu9))
- **Program:** FOSSEE eSim Summer Fellowship 2026