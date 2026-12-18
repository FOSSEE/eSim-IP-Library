# mchcodc44 - Manchester Encoder/Decoder Codec

## Description

This IP implements an IEEE 802.3 compliant Manchester Encoder and 16x oversampling Clock/Data Recovery (CDR) Decoder wired in a mixed-signal loopback configuration.

## Block Diagram

![mchcodc44 Block Diagram](mchcodc44_block_diagram.png)

## Interface

### Inputs
- `clk (16x baud)`
- `rst_n (1-bit)`
- `data_in (1-bit)`
- `valid_in (1-bit)`

### Outputs
- `m_out (1-bit)`
- `tx_req (1-bit)`
- `data_out (1-bit)`
- `data_valid (1-bit)`

## Working Principle

The encoder drives `~data_in` for ticks 0-7 and `data_in` for ticks 8-15, requesting the next bit via `tx_req` at tick 14. The decoder synchronizes the line, locks onto mid-bit transitions (resynchronizing within ticks 6-10), samples the recovered bit at tick 12, and pulses `data_valid`.

## Verification & Simulation

Verified transmitting `8'hA3` in `manchester_codec_tb.v` and simulated in eSim (`manchester_codec.kicad_sch`) at 10 MHz (625 kHz baud) over a 10 us transient run.

## Files Included

- `Verilog Files/`: Synthesizable Verilog HDL source and testbench files.
- `eSim Test Circuit Project Files/`: KiCad schematic, eSim project file, SPICE netlists, and simulation outputs.
- `mchcodc44_block_diagram.png`: Block diagram of the IP core.

## Author & Contact

- **Author:** Hema Chandu (GitHub: [hemachandu9](https://github.com/hemachandu9))
- **Program:** FOSSEE eSim Summer Fellowship 2026