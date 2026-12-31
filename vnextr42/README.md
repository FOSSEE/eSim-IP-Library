# vnextr42 - Von Neumann Randomness Extractor

## Description

This IP implements John von Neumann's debiasing algorithm for True Random Number Generators (TRNGs), removing static probability bias from a raw entropy bitstream to produce an unbiased 50/50 output.

## Block Diagram

![vnextr42 Block Diagram](vnextr42_block_diagram.png)

## Interface

### Inputs
- `clk (1-bit)`
- `rst_n (1-bit)`
- `raw_bit_in (1-bit)`
- `raw_valid_in (1-bit)`

### Outputs
- `rnd_bit_out (1-bit)`
- `rnd_valid_out (1-bit)`

## Working Principle

The 2-state FSM inspects non-overlapping pairs of valid input bits: `01` emits `rnd_bit_out = 0` with `rnd_valid_out = 1`, `10` emits `rnd_bit_out = 1` with `rnd_valid_out = 1`, and identical pairs (`00` or `11`) are discarded with `rnd_valid_out = 0`.

## Verification & Simulation

Verified in `tb_von_neumann_extractor.v` and co-simulated in eSim (`von_neumann.kicad_sch`) over 200 us, generating clean 50/50 debiased output strobes.

## Files Included

- `Verilog Files/`: Synthesizable Verilog HDL source and testbench files.
- `eSim Test Circuit Project Files/`: KiCad schematic, eSim project file, SPICE netlists, and simulation outputs.
- `vnextr42_block_diagram.png`: Block diagram of the IP core.

## Author & Contact

- **Author:** Hema Chandu (GitHub: [hemachandu9](https://github.com/hemachandu9))
- **Program:** FOSSEE eSim Summer Fellowship 2026