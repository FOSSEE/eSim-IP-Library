# jtagtap42 — JTAG Test Access Port Controller

## Description

A synthesizable IEEE 1149.1 JTAG Test Access Port (TAP) controller (`jtag_tap_fsm`, `jtag_tap_controller`) and two-device serial scan-chain wrapper (`jtag_chain_top`) built for FOSSEE eSim 2.6 mixed-signal simulation. It implements the full 16-state IEEE 1149.1 TAP state machine, a parameterized Instruction Register, `IDCODE` and `BYPASS` Data Registers, and falling-edge `TDO`/`TDO_EN` output timing.

## Features

- Complete 16-state IEEE 1149.1 TAP FSM (`jtag_tap_fsm`): `TEST_LOGIC_RESET`, `RUN_TEST_IDLE`, `SELECT_DR_SCAN`, `CAPTURE_DR`, `SHIFT_DR`, `EXIT1_DR`, `PAUSE_DR`, `EXIT2_DR`, `UPDATE_DR`, `SELECT_IR_SCAN`, `CAPTURE_IR`, `SHIFT_IR`, `EXIT1_IR`, `PAUSE_IR`, `EXIT2_IR`, `UPDATE_IR`, stepping on rising `TCK` with asynchronous active-low `TRST_N`.
- Separated shift (`ir_shift_reg`) and latched active (`active_ir`) Instruction Register (`IR_WIDTH = 4` default), capturing the standard `...01` (`CAPTURE_IR_PATTERN`) in `CAPTURE_IR` and defaulting to `IDCODE_INST` on reset or `TEST_LOGIC_RESET`.
- Implemented instructions and Data Registers (`jtag_tap_controller`):
  - `IDCODE` (`IDCODE_INST`, default `4'b0001`): 32-bit `idcode_reg` capturing parameterized `IDCODE_VAL` (default `32'h12345679`; chain devices use `DEV0_IDCODE = 32'h12345679` and `DEV1_IDCODE = 32'h2468ACE1`).
  - `BYPASS` (`BYPASS_INST`, all-ones `4'b1111`): 1-bit `bypass_reg` capturing `1'b0`, also selected as the safe fallback for all unimplemented IR opcodes.
- Falling-edge `negedge TCK` registered `TDO` and explicit `TDO_EN` (asserted active-high strictly during `SHIFT_IR` and `SHIFT_DR`).
- Two-device daisy-chain top wrapper (`jtag_chain_top`) linking `u_dev0.TDO` to `u_dev1.TDI` across shared `TCK`, `TMS`, and `TRST_N`.

## Architecture

```mermaid
flowchart LR
    PINS["TCK, TMS, TDI, TRST_N"] --> DEV0["u_dev0: jtag_tap_controller (DEV0_IDCODE=0x12345679)"]
    subgraph TAP["Inside each jtag_tap_controller"]
        direction LR
        FSM["jtag_tap_fsm (16 IEEE 1149.1 States)"] -->|"capture_ir/dr, shift_ir/dr, update_ir, tlr_next"| IR["IR Shift & Active IR Decoder"]
        IR -->|"dr_select"| DR["Data Registers: IDCODE (32-bit) / BYPASS (1-bit)"]
        DR --> TDO_FF["negedge TCK Output Reg (TDO, TDO_EN)"]
    end
    DEV0 -->|"chain_tdo_0_1"| DEV1["u_dev1: jtag_tap_controller (DEV1_IDCODE=0x2468ACE1)"]
    DEV1 --> OUT["TDO, TDO_EN"]
```


## Interface Bit Count (4 Input, 2 Output)

The numeric suffix (`jtagtap42`) counts **4 input bits** and **2 output bits** on `jtag_chain_top`:

- **Inputs (4 bits):** `TCK`, `TMS`, `TDI`, `TRST_N`
- **Outputs (2 bits):** `TDO`, `TDO_EN`

## Project Contents

- `Verilog_Files/`: Synthesizable Verilog RTL modules (`Verilog_Files/jtag_chain_top.v`, `Verilog_Files/rtl/jtag_tap_controller.v`, `Verilog_Files/rtl/jtag_tap_fsm.v`).
- `Verilog_Files/tb/`: Verification testbench harness (`Verilog_Files/tb/tb_jtag_tap_controller.v`, `Verilog_Files/tb/tb_jtag_chain_top.v`).
- `eSim_Project_Files/JTAG_TAP/`: eSim 2.6 project, KiCad schematic, netlists, and simulation settings (`JTAG_TAP.proj`, `JTAG_TAP.kicad_sch`, `JTAG_TAP.cir`, `JTAG_TAP.cir.out`, `JTAG_TAP.net`, `analysis`). Original module and schematic filenames are preserved unmodified so the `.cir.out` netlists and schematics open consistently.
- `waveforms/`: Original schematic capture and Ngspice simulation waveform PNGs (`Schematic.png`, `TCK_Clock.png`, `TDI_Serial_Input.png`, `TDO_EN_Enable.png`, `TDO_Serial_Output.png`, `TMS_Mode_Select.png`, `TRST_N_Reset.png`).

## Verification

- **Icarus Verilog testbenches (saved logs in original workspace):**
  - `tb_jtag_tap_controller.v` (`tb_jtag_tap_controller.log`): `338 / 338` checks passed (`0` failed) across Tests 2–9 covering an exhaustive 16-state/32-edge FSM walk, reset-to-IDCODE readout, BYPASS 1-bit delay, unsupported-opcode BYPASS fallback, `PAUSE_IR`/`PAUSE_DR` resume, 5-cycle `TMS=1` reset from all 16 states, asynchronous `TRST_N` reset, and parameterized `IR_WIDTH = 5`.
  - `tb_jtag_chain_top.v` (`tb_jtag_chain_top.log`): `385 / 385` checks passed (`0` failed) across Tests 1–7 verifying two-device reset, 2-bit BYPASS chain delay, 64-bit chained `IDCODE` readout (`u_dev1` then `u_dev0`), mixed `BYPASS`/`IDCODE` configurations (`33`-bit scan path), `Pause-IR`/`Pause-DR`, and 5-cycle `TMS` reset.
- **Mixed-signal eSim/Ngspice simulation (`850 us` transient at `100 kHz` `tck_in`):** Captured in `waveforms/`, verifying `trst_n_in` release, `tms_in` scan navigation, `tdi_in` serial bits, `tdo_en_out` assertion exclusively during active shift windows (`~50 us` to `~770 us`), and serialized 64-bit chained IDCODE + `tdi_in` flush output on `tdo_out`.

## Limitations

- Implements only `IDCODE` (`4'b0001` default) and `BYPASS` (`4'b1111`, plus unsupported-opcode fallback); does not implement `EXTEST`, `SAMPLE`/`PRELOAD`, boundary-scan cells (`BSR`), or user debug registers (`update_dr` from `jtag_tap_fsm` is unused in `jtag_tap_controller`).
- Uses explicit `TDO_EN` output gating instead of tri-state `1'bz` high-impedance control for eSim/NgVeri compatibility.
