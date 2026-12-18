# digagc42 - 8-Bit Digital Automatic Gain Control

## Description

This IP implements an 8-bit Digital Automatic Gain Control (AGC) unit in Verilog HDL. It regulates output signal amplitude near a programmable target using a Q4.4 fixed-point multiplier, signed saturation logic, and multiplier-free feedback gain adaptation.

## Block Diagram

![digagc42 Block Diagram](digagc42_block_diagram.png)

## Interface

### Inputs
- `clk (1-bit)`
- `rst (1-bit)`
- `xin[7:0] (signed)`
- `target[7:0]`

### Outputs
- `yout[7:0] (signed)`
- `gain[7:0] (Q4.4)`

## Working Principle

On every rising edge of `clk`, the input `xin` is multiplied by the 8-bit unsigned Q4.4 gain register, scaled right by 4 bits, and saturated to `[-128, +127]` to produce `yout`. The error `target - |yout|` is scaled by `1/8` (arithmetic right-shift by 3) to update `gain` with underflow clamping at zero.

## Verification & Simulation

Verified with `tb_agc.v` and simulated in eSim (`agc_8bit.kicad_sch`) using a 1 MHz sine input, 100 MHz clock, and 8-bit ADC/DAC bridges over a 5 us transient window.

## Files Included

- `Verilog Files/`: Synthesizable Verilog HDL source and testbench files.
- `eSim Test Circuit Project Files/`: KiCad schematic, eSim project file, SPICE netlists, and simulation outputs.
- `digagc42_block_diagram.png`: Block diagram of the IP core.

## Author & Contact

- **Author:** Hema Chandu (GitHub: [hemachandu9](https://github.com/hemachandu9))
- **Program:** FOSSEE eSim Summer Fellowship 2026