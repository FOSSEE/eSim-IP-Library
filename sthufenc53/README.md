# sthufenc53 - Static Huffman Encoder

## Description

This IP implements a streaming Static Huffman Encoder that maps 8-bit ASCII symbols (`A` through `H`) to variable-length prefix-free codes (2 to 5 bits) and packs them MSB-first into aligned 8-bit output bytes.

## Block Diagram

![sthufenc53 Block Diagram](sthufenc53_block_diagram.png)

## Interface

### Inputs
- `clk (1-bit)`
- `rst_n (1-bit)`
- `in_valid (1-bit)`
- `in_last (1-bit)`
- `in_symbol[7:0]`

### Outputs
- `out_byte[7:0]`
- `out_valid (1-bit)`
- `busy (1-bit)`

## Working Principle

Each valid input symbol looks up its MSB-aligned code and bit length in a combinational LUT and shifts it into a 32-bit accumulator. Whenever at least 8 bits accumulate, the top byte is emitted with `out_valid = 1`. Asserting `in_last` triggers a zero-padded flush of any remaining partial byte.

## Verification & Simulation

Verified across 8 test cases in `tb_huffman_encoder.v` and simulated in eSim (`huffman_encoder.kicad_sch`) encoding symbol `'A'` (`8'h41`) and flushing `0x00`.

## Files Included

- `Verilog Files/`: Synthesizable Verilog HDL source and testbench files.
- `eSim Test Circuit Project Files/`: KiCad schematic, eSim project file, SPICE netlists, and simulation outputs.
- `sthufenc53_block_diagram.png`: Block diagram of the IP core.

## Author & Contact

- **Author:** Hema Chandu (GitHub: [hemachandu9](https://github.com/hemachandu9))
- **Program:** FOSSEE eSim Summer Fellowship 2026