# bresline74 - Bresenham Line Drawing Engine

## Description

This IP implements a hardware Bresenham Line Drawing Engine supporting 10-bit coordinates across all 8 octants. It rasterizes discrete pixel paths between `(x0, y0)` and `(x1, y1)` at one pixel per clock cycle using strictly integer additions, subtractions, and shifts.

## Block Diagram

![bresline74 Block Diagram](bresline74_block_diagram.png)

## Interface

### Inputs
- `clk (1-bit)`
- `rst (1-bit)`
- `x0[9:0]`
- `y0[9:0]`
- `x1[9:0]`
- `y1[9:0]`
- `start (1-bit)`

### Outputs
- `pixel_x[9:0]`
- `pixel_y[9:0]`
- `pixel_valid (1-bit)`
- `done (1-bit)`

## Working Principle

When `start` is asserted, the `INIT` state latches endpoints, computes `|dx|` and `|dy|`, swaps primary/secondary axes if `|dy| > |dx|`, and initializes the 12-bit error term. During `DRAW`, `pixel_valid` asserts while stepping along the line until the endpoint is reached, followed by a single-cycle `done` pulse.

## Verification & Simulation

Verified across all 8 octants in `tb_bresenham_line.v` and co-simulated in eSim (`bresenham_line_drawing.kicad_sch`) rasterizing `(0,0) -> (5,3)` over 6 active clock cycles.

## Files Included

- `Verilog Files/`: Synthesizable Verilog HDL source and testbench files.
- `eSim Test Circuit Project Files/`: KiCad schematic, eSim project file, SPICE netlists, and simulation outputs.
- `bresline74_block_diagram.png`: Block diagram of the IP core.

## Author & Contact

- **Author:** Hema Chandu (GitHub: [hemachandu9](https://github.com/hemachandu9))
- **Program:** FOSSEE eSim Summer Fellowship 2026