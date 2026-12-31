# deltamod1018 — Delta Modulation Encoder and Decoder

## Description

A synthesizable Verilog fixed-step Linear Delta Modulation (DM) encoder and decoder IP (`delta_encoder`, `delta_decoder`, and loopback top wrapper `delta_codec_top`) configured for FOSSEE eSim 2.6 mixed-signal simulation. The encoder tracks an 8-bit signed PCM input using a 1-bit differential stream (`dm_bit`) and local accumulator feedback, while the decoder integrates the received stream to reconstruct the quantized signal.

## Features

- Fixed 8-bit signed arithmetic (`DATA_WIDTH = 8`), supporting two's-complement signal values in the range `-128` (`MIN_LEVEL`) to `+127` (`MAX_LEVEL`).
- Configurable linear step size via parameter `STEP_SIZE` (default `4`; valid parameter range `1 <= STEP_SIZE < 256` for 8-bit NgVeri port compatibility).
- Combinational comparator in `delta_encoder` (`sample_code > tx_level`) driving 1-bit `dm_bit`, 1-cycle `dm_valid` strobe, and signed saturating accumulator updates (`tx_level` clamped to `[-128, +127]`).
- Synchronous `delta_decoder` accumulating `+STEP_SIZE` when `dm_bit == 1` and `-STEP_SIZE` when `dm_bit == 0` while `dm_valid == 1`, saturated identically to `[-128, +127]`.
- Synchronous active-high reset (`rst`) initializing accumulators (`tx_level`, `rx_level`) and `dm_bit`/`dm_valid` to `0`.

## Architecture

```mermaid
flowchart LR
    IN["clk, rst, sample_code[7:0] (signed -128..+127)"] --> ENC["delta_encoder (U2)"]
    ENC -->|"Compare sample_code > tx_level, update tx_level +/- STEP_SIZE"| TXL["tx_level[7:0] (1 clk latency)"]
    ENC -->|"dm_bit, dm_valid"| DEC["delta_decoder (U1)"]
    DEC -->|"Integrate +/- STEP_SIZE clamped to [-128, +127]"| RXL["rx_level[7:0] (2 clk total latency)"]
```


## Interface Bit Count (10 Input, 18 Output)

The numeric suffix (`deltamod1018`) counts **10 input bits** and **18 output bits** on `delta_codec_top` (`delta_encoder` + `delta_decoder` in eSim schematic):

- **Inputs (10 bits):** `clk`, `rst`, `sample_code[7:0]`
- **Outputs (18 bits):** `dm_bit`, `dm_valid`, `tx_level[7:0]`, `rx_level[7:0]`

## Project Contents

- `Verilog_Files/`: Synthesizable Verilog RTL modules (`Verilog_Files/delta_codec_top.v`, `Verilog_Files/rtl/delta_encoder.v`, `Verilog_Files/rtl/delta_decoder.v`).
- `Verilog_Files/tb/`: Verification testbench harness (`Verilog_Files/tb/tb_delta_codec.v`).
- `eSim_Project_Files/Delta/`: eSim 2.6 project, KiCad schematic, netlists, and simulation settings (`Delta.proj`, `Delta.kicad_sch`, `Delta.cir`, `Delta.cir.out`, `Delta.net`, `analysis`). Original module and schematic filenames are preserved unmodified so the `.cir.out` netlists and schematics open consistently.
- `waveforms/`: Original schematic capture and Ngspice simulation waveform PNGs (`Clock, Reset & Input Sample.png`, `Encoded 1-Bit DM Channel.png`, `schematic.png`, `Sign_MSB_Pair_TX_vs_RX_76.png`, `TX_vs_RX_10.png`, `TX_vs_RX_32.png`, `TX_vs_RX_54.png`).

## Verification

- **Icarus Verilog testbench (`tb_delta_codec.v`, log `sim.log` in original workspace):** `12 / 12` self-checking tests passed (`0` failures, `0` errors across `1,039` clock cycles), verifying Reset, Increasing, Decreasing, Constant, Triangular, Sine LUT, Sudden Positive/Negative Steps, Positive Saturation (`+127`), Negative Saturation (`-128`), Tracking & Parameterization (`STEP_SIZE = 4`), and Reset Recovery.
- **Mixed-signal eSim/Ngspice simulation (`700 us` transient at `100 kHz` clock):** Captured in `waveforms/`, demonstrating `dm_bit0` pulse modulation (`Encoded 1-Bit DM Channel.png`), `dm_valid0` assertion post-reset, and bit-by-bit staircase tracking between `tx_level[7:0]` and `rx_level[7:0]` across all four bit-pair plots (`TX_vs_RX_10`, `TX_vs_RX_32`, `TX_vs_RX_54`, `Sign_MSB_Pair_TX_vs_RX_76`) with `1`-clock (`10 us`) decoder offset.

## Limitations

- Fixed 8-bit signed datapath (`localparam DATA_WIDTH = 8`) and non-adaptive step size (`STEP_SIZE = 4` default); large step transitions exhibit slope overload (`+/- STEP_SIZE` per clock) and constant levels exhibit granular hunting oscillation (`+/- STEP_SIZE`).
- Decoder relies on an error-free `dm_bit`/`dm_valid` link (no framing or channel error correction; bit errors introduce persistent DC offset until reset).
- In `eSim_Project_Files/Delta/Delta.kicad_sch`, only `sample_code[7:6]` are connected to stimulus sources (`sample_code[5:0]` are tied to `0`).
