# rgbycbcr53 - RGB to YCbCr Color Space Converter

## Description

This IP implements a synchronous 8-bit fixed-point RGB-to-YCbCr color space converter compliant with ITU-R BT.601 coefficients, avoiding floating-point arithmetic.

## Block Diagram

![rgbycbcr53 Block Diagram](rgbycbcr53_block_diagram.png)

## Interface

### Inputs
- `clk (1-bit)`
- `rst (1-bit)`
- `R[7:0]`
- `G[7:0]`
- `B[7:0]`

### Outputs
- `Y[7:0]`
- `Cb[7:0]`
- `Cr[7:0]`

## Working Principle

Fractional BT.601 coefficients are scaled by 256 so all multiplications remain integer operations, with `+32768` encoding the `+128` Cb/Cr offset. Slicing bits `[15:8]` performs division by 256 with zero hardware cost, registering `Y`, `Cb`, and `Cr` on every clock edge.

## Verification & Simulation

Verified across White, Black, Red, Green, and Blue test vectors in `tb_rgb2ycbcr.v` and simulated in eSim (`rgb2ycbcr.kicad_sch`) for White `(255,255,255) -> (255,128,128)`.

## Files Included

- `Verilog Files/`: Synthesizable Verilog HDL source and testbench files.
- `eSim Test Circuit Project Files/`: KiCad schematic, eSim project file, SPICE netlists, and simulation outputs.
- `rgbycbcr53_block_diagram.png`: Block diagram of the IP core.

## Author & Contact

- **Author:** Hema Chandu (GitHub: [hemachandu9](https://github.com/hemachandu9))
- **Program:** FOSSEE eSim Summer Fellowship 2026