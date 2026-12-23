# burstdet312 — Programmable Burst Detector

## Description

A synthesizable Verilog programmable pulse-train burst detector IP (`burst_detector`, `pulse_synchronizer`, `rising_edge_detector`) designed for FOSSEE eSim 2.6 mixed-signal simulation. It synchronizes an asynchronous `pulse_in` input into the `clk` domain, detects qualified rising edges, counts contiguous pulses separated by no more than `MAX_GAP_CYCLES`, and flags valid bursts meeting `MIN_PULSES` upon gap timeout.

## Features

- Two-flip-flop metastability synchronizer (`pulse_synchronizer`: `sync_ff1 -> sync_ff2`) feeding a 1-cycle rising-edge detector (`rising_edge_detector`: `signal_in & ~prev_signal`).
- Parameterizable burst qualification thresholds (`MIN_PULSES = 4`, `MAX_GAP_CYCLES = 8`, `COUNTER_WIDTH = 8`, `GAP_COUNTER_WIDTH = 16`).
- Two-state burst tracking FSM (`IDLE`, `ACTIVE`) asserting `busy` while active, 1-cycle `burst_done` upon timeout, and 1-cycle `burst_detected` if `pulse_count >= MIN_PULSES`.
- Off-by-one-safe timeout boundary rule: cycle `0` enters `ACTIVE` (`pulse_count = 1`, `gap_counter = 0`); on cycle `MAX_GAP_CYCLES` (`gap_counter >= MAX_GAP_CYCLES - 1`), a simultaneous `rising_edge` takes priority to extend the burst and reset `gap_counter` to `0`, whereas absence of an edge closes and latches the burst.
- Saturating pulse counter clamping at `8'hFF` (`255`) while asserting latched `burst_overflow` upon overflow.

## Architecture

```mermaid
flowchart LR
    IN["pulse_in (async), clk, reset_n"] --> SYNC["pulse_synchronizer (2-FF)"]
    SYNC -->|"pulse_sync"| EDGE["rising_edge_detector"]
    EDGE -->|"rising_edge (1 clk pulse)"| FSM["burst_detector FSM (IDLE / ACTIVE) + Pulse & Gap Counters"]
    FSM --> OUT["busy, burst_done, burst_detected, burst_pulse_count[7:0], burst_overflow"]
```


## Interface Bit Count (3 Input, 12 Output)

The numeric suffix (`burstdet312`) counts **3 input bits** and **12 output bits** on `burst_detector`:

- **Inputs (3 bits):** `clk`, `reset_n`, `pulse_in`
- **Outputs (12 bits):** `busy`, `burst_done`, `burst_detected`, `burst_pulse_count[7:0]`, `burst_overflow`

## Project Contents

- `Verilog_Files/`: Synthesizable Verilog RTL modules (`Verilog_Files/burst_detector.v`, `Verilog_Files/rtl/pulse_synchronizer.v`, `Verilog_Files/rtl/rising_edge_detector.v`).
- `Verilog_Files/tb/`: Verification testbench harness (`Verilog_Files/tb/tb_burst_detector.v`).
- `eSim_Project_Files/Burst/`: eSim 2.6 project, KiCad schematic, netlists, and simulation settings (`Burst.proj`, `Burst.kicad_sch`, `Burst.cir`, `Burst.cir.out`, `Burst.net`, `analysis`). Original module and schematic filenames are preserved unmodified so the `.cir.out` netlists and schematics open consistently.
- `waveforms/`: Original schematic capture and Ngspice simulation waveform PNGs (`Control_Status.png`, `Counter Readout.png`, `full count 0_7.png`, `Inputs.png`, `schematic.png`, `Zoomed Cycle-Accurate Timeout View.png`).

## Verification

- **Icarus Verilog testbench (`tb_burst_detector.v`, log `sim.log` in original workspace):** `10 / 10` test cases passed (`0` failed, `0` total errors) across `TC1`–`TC10`, covering `0`, `1`, `2`, `4`, and `6` input pulses, variable sub-timeout gaps, separation across `gap > MAX_GAP_CYCLES`, exact boundary priority (`gap = 8` extends burst vs. `gap = 9` splits burst), active-burst reset, and 8-bit `255` saturation / `burst_overflow`.
- **Mixed-signal eSim/Ngspice simulation (`120 us` transient at `1 MHz` `clk0`):** Captured in `waveforms/`, showing four pulse-train bursts (`15`, `10`, `5`, and `2` pulses): the first three assert `burst_detected0 = 1` with `burst_done0 = 1` (`burst_pulse_count = 15`, `10`, `5`), while the 2-pulse train closes with `burst_done0 = 1` and `burst_detected0 = 0`, and `burst_overflow0` remains `0`.

## Limitations

- `burst_pulse_count[7:0]` uses a literal 8-bit port declaration for eSim NgVeri compatibility and saturates at `255` with `burst_overflow` rather than wrapping.
- `pulse_in` traverses a 2-FF synchronizer and 1-cycle edge detector (`3` clock cycles of pipeline path); input pulses narrower than one `clk` period may not be reliably captured.
- `MIN_PULSES` (`4`) and `MAX_GAP_CYCLES` (`8`) are compile-time parameters rather than runtime programmable registers.
