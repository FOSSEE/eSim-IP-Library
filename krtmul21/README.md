# krtmul21 - 8-Bit Signed Karatsuba Multiplier

## Description

This IP implements a purely combinational 8-bit signed Karatsuba multiplier producing a 16-bit signed product `P = A * B` using three sub-multiplications instead of four.

## Block Diagram

![krtmul21 Block Diagram](krtmul21_block_diagram.png)

## Interface

### Inputs
- `A[7:0] (signed)`
- `B[7:0] (signed)`

### Outputs
- `P[15:0] (signed)`

## Working Principle

Input signs are XORed to compute `sign_P` while magnitudes are split into upper and lower 4-bit nibbles. Partial products `z2 = A1*B1`, `z0 = A0*B0`, and `z1 = (A1+A0)*(B1+B0) - z2 - z0` are shifted and summed into `P_unsigned`, then negated if `sign_P` is high.

## Verification & Simulation

Verified with randomized vectors in `tb_karatsuba_8bit.v` and simulated in eSim (`karatsuba_8bit.kicad_sch`) multiplying `A = -3` and `B = +4` to yield `0xFFF4` (`-12`).

## Files Included

- `Verilog Files/`: Synthesizable Verilog HDL source and testbench files.
- `eSim Test Circuit Project Files/`: KiCad schematic, eSim project file, SPICE netlists, and simulation outputs.
- `krtmul21_block_diagram.png`: Block diagram of the IP core.

## Author & Contact

- **Author:** Hema Chandu (GitHub: [hemachandu9](https://github.com/hemachandu9))
- **Program:** FOSSEE eSim Summer Fellowship 2026