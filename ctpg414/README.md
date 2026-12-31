# ctpg414 — Configurable Test Pattern Generator

## Description

A parameterized, synthesizable Verilog-2001 configurable test pattern generator IP (`configurable_test_pattern_generator`) alongside four fixed-width NgVeri wrappers (`tpg_8bit`, `tpg_16bit`, `tpg_32bit`, `tpg_64bit`) designed for FOSSEE eSim 2.6 mixed-signal co-simulation. Upon `start`, it sequentially outputs five deterministic test vectors under a release-gated synchronous `case_done` handshake.

## Features

- Parameterizable data widths (`8`, `16` default, `32`, `64` bits) via `DATA_WIDTH` (sliced `[DATA_WIDTH-1:0]`) and dedicated eSim NgVeri wrappers (`tpg_8bit.v`, `tpg_16bit.v`, `tpg_32bit.v`, `tpg_64bit.v`).
- Five deterministic output vectors identified by `pattern_id[2:0]`:
  - `0`: All zeros (`64'h0000000000000000`)
  - `1`: All ones (`64'hFFFFFFFFFFFFFFFF`)
  - `2`: Alternating bits (`64'hAAAAAAAAAAAAAAAA`)
  - `3`: Custom pattern 4 (`CUSTOM_PATTERN_4`, default `64'h0246024602460246`)
  - `4`: Custom pattern 5 (`CUSTOM_PATTERN_5`, default `64'h1357135713571357`)
- Four-state synchronous FSM (`ST_IDLE`, `ST_WAIT_DONE`, `ST_WAIT_RELEASE`, `ST_DONE`) with active-high synchronous `reset`.
- Release-gated handshake protocol: in `ST_WAIT_DONE`, the generator holds `data_out`, `pattern_id`, `data_valid = 1`, and `busy = 1` while ignoring `start`; asserting `case_done = 1` moves to `ST_WAIT_RELEASE` (`data_valid <= 0`) and waits until `case_done` returns LOW before advancing to the next pattern or entering `ST_DONE` (`all_done = 1`, `busy = 0`), preventing multi-cycle `case_done` pulses from skipping vectors.

## Architecture

```mermaid
flowchart LR
    CTRL["clk, reset, start, case_done"] --> WRAPS["NgVeri Wrappers: tpg_8bit (U1), tpg_16bit (U2), tpg_32bit (U3), tpg_64bit (U4)"]
    subgraph CORE["configurable_test_pattern_generator #(DATA_WIDTH)"]
        direction LR
        FSM["4-State FSM: ST_IDLE -> ST_WAIT_DONE -> ST_WAIT_RELEASE -> ST_DONE"] -->|"next_pattern_id[2:0]"| PAT["5-Pattern Vector Mux & Width Slice [DATA_WIDTH-1:0]"]
    end
    WRAPS --> CORE
    PAT --> OUT["data_out[W-1:0], pattern_id[2:0], data_valid, busy, all_done"]
```


## Interface Bit Count (4 Input, 14 Output)

The numeric suffix (`ctpg414`) counts **4 input bits** and **14 output bits** on `tpg_8bit` (`tpg_8bit`, `tpg_16bit`, `tpg_32bit`, `tpg_64bit` wrapping `configurable_test_pattern_generator`):

- **Inputs (4 bits):** `clk`, `reset`, `start`, `case_done`
- **Outputs (14 bits):** `data_out[7:0]` (for `tpg_8bit` eSim probe; `16`/`32`/`64`-bit wrappers also included), `pattern_id[2:0]`, `data_valid`, `busy`, `all_done`

## Project Contents

- `Verilog_Files/`: Synthesizable Verilog RTL modules (`Verilog_Files/configurable_test_pattern_generator.v`, `Verilog_Files/tpg_8bit.v`, `Verilog_Files/tpg_16bit.v`, `Verilog_Files/tpg_32bit.v`, `Verilog_Files/tpg_64bit.v`).
- `Verilog_Files/tb/`: Verification testbench harness (`Verilog_Files/tb/configurable_test_pattern_generator_tb.v`).
- `eSim_Project_Files/Test_Pattern_Generator/`: eSim 2.6 project, KiCad schematic, netlists, and simulation settings (`Test_Pattern_Generator.proj`, `Test_Pattern_Generator.kicad_sch`, `Test_Pattern_Generator.cir`, `Test_Pattern_Generator.cir.out`, `Test_Pattern_Generator.net`, `analysis`). Original module and schematic filenames are preserved unmodified so the `.cir.out` netlists and schematics open consistently.
- `waveforms/`: Original schematic capture and Ngspice simulation waveform PNGs (`inputs.png`, `outputs 1.png`, `schematic.png`, `tpg_8bit_output.png`).

## Verification

- **Standalone RTL verification across all four widths (`configurable_test_pattern_generator_tb.v`, saved logs in original workspace):**
  - Passed with `0` errors across all 10 test scenarios for `DATA_WIDTH = 8` (`tb_w8.log`), `DATA_WIDTH = 16` (`tb_w16.log`), `DATA_WIDTH = 32` (`tb_w32.log`), and `DATA_WIDTH = 64` (`tb_w64.log`), verifying reset, sequence ordering `0`–`4`, variable-latency and sustained `case_done` handshakes, busy-state `start` immunity, mid-operation reset, and post-completion restart.
  - Custom parameter override logs (`tb_ov8.log`, `tb_ov32.log`) and wrapper smoke verification (`wrappers_smoke.log`: `WRAPPERS_SMOKE_ERRORS=0`) confirmed all four fixed-width wrappers (`tpg_8bit`, `tpg_16bit`, `tpg_32bit`, `tpg_64bit`).
- **eSim 8-bit analog mixed-signal observation (`Test_Pattern_Generator.kicad_sch`, `40 us` transient at `1 MHz` `clk_0`):** All four wrapper blocks (`U1`–`U4`) share control inputs on the schematic, **while only `tpg_8bit` (`U1`) outputs are wired to `dac_bridge` analog probes** (`tpg_8bit_op[7:0]`, `tpg_8bit_data_valid`, `tpg_8bit_busy`, `tpg_8bit_all_done`). `waveforms/` verifies `tpg_8bit` outputting `0x00`, `0xFF`, `0xAA`, `0x46`, `0x57` across five release-gated handshakes, ignoring the busy `start_0` pulse at `11–12 us`, asserting `tpg_8bit_all_done`, and restarting at `35 us`.

## Limitations

- Produces a fixed 5-pattern sequence (`0`–`4`); does not implement PRBS/LFSR generation or dynamically runtime-writable pattern memory (`CUSTOM_PATTERN_4`/`CUSTOM_PATTERN_5` are synthesis/elaboration-time parameters).
- Fixed-width wrapper modules (`tpg_8bit`..`tpg_64bit`) are required for eSim NgVeri model generation because NgVeri expects fixed top-level port widths.
- In `eSim_Project_Files/Test_Pattern_Generator/Test_Pattern_Generator.kicad_sch`, outputs of `tpg_16bit`, `tpg_32bit`, and `tpg_64bit` (`U2`–`U4`) are left unconnected, so analog Ngspice waveforms (`waveforms/`) document `tpg_8bit` only while wider widths are verified in standalone RTL simulation.
