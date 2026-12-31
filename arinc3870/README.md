# arinc3870 — ARINC 429 Transmitter and Receiver

## Description

A synthesizable Verilog ARINC 429 32-bit avionics data bus transmitter and receiver IP (`arinc429_tx`, `arinc429_rx`, and loopback top wrapper `arinc429_top`) packaged for FOSSEE eSim 2.6 mixed-signal simulation. It implements Bipolar Return-to-Zero (BPRZ) logical signaling (`tx_pos` / `tx_neg`), selectable bit rates (`100 kbps` high-speed and `12.5 kbps` low-speed from `CLK_FREQ_HZ`), odd parity generation/checking, and 4-bit-period inter-word gap enforcement.

## Features

- Standard 32-bit ARINC 429 word framing and bit ordering: Label `[7:0]` (MSB-first), SDI `[1:0]` (LSB-first), Data `[18:0]` (LSB-first), SSM `[1:0]` (LSB-first), and Odd Parity bit `[31]` (`~^word[30:0]`).
- Configurable baud rates via `rate_sel` and `CLK_FREQ_HZ` parameter (default `1_000_000` Hz yielding `10` cycles/bit at `100 kbps` and `80` cycles/bit at `12.5 kbps`).
- BPRZ logical encoding (`tx_pos=1, tx_neg=0` for `1`; `tx_pos=0, tx_neg=1` for `0` during first half-bit, returning to Null `0,0` in second half) and minimum 4-bit inter-word Null gap (`ST_GAP`).
- Receiver (`arinc429_rx`) with dual 2-flip-flop synchronizers, midpoint/pulse tracking (`ST_WAIT_START`, `ST_PULSE`, `ST_RTZ`, `ST_CHECK_WORD`, `ST_GAP_TRACK`), odd parity verification (`parity_error`), illegal simultaneous `rx_pos & rx_neg` conflict detection, gap-violation checking, and timeout detection (`frame_error`).
- Optional internal digital loopback selector (`loopback_en`) in `arinc429_top`.

## Architecture

```mermaid
flowchart LR
    CTRL["clk, rst_n, rate_sel, tx_start"] --> TX["arinc429_tx (U1)"]
    PAYLOAD["tx_label[7:0], tx_sdi[1:0], tx_data[18:0], tx_ssm[1:0]"] --> TX
    TX -->|"tx_pos / tx_neg (BPRZ + 4-bit Null Gap)"| DAC["eSim dac_bridge_2 (U3)"]
    TX -->|"tx_busy, tx_done"| TXSTAT["TX Status"]
    DAC -->|"tx_pos / tx_neg"| ADC["eSim adc_bridge_2 (U4)"]
    ADC -->|"rx_pos / rx_neg (or loopback_en in arinc429_top)"| RX["arinc429_rx (U2)"]
    RX --> DEC["rx_word[31:0], rx_label, rx_sdi, rx_data, rx_ssm"]
    RX --> FLG["rx_valid, parity_error, frame_error"]
```


## Interface Bit Count (38 Input, 70 Output)

The numeric suffix (`arinc3870`) counts **38 input bits** and **70 output bits** on `arinc429_top` (`arinc429_tx` + `arinc429_rx` in eSim schematic):

- **Inputs (38 bits):** `clk`, `rst_n`, `rate_sel`, `loopback_en`, `tx_start`, `tx_label[7:0]`, `tx_sdi[1:0]`, `tx_data[18:0]`, `tx_ssm[1:0]`, `rx_pos_ext`, `rx_neg_ext`
- **Outputs (70 bits):** `tx_pos`, `tx_neg`, `tx_busy`, `tx_done`, `rx_label[7:0]`, `rx_sdi[1:0]`, `rx_data[18:0]`, `rx_ssm[1:0]`, `rx_word[31:0]`, `rx_valid`, `parity_error`, `frame_error`

## Project Contents

- `Verilog_Files/`: Synthesizable Verilog RTL modules (`Verilog_Files/arinc429_top.v`, `Verilog_Files/rtl/arinc429_tx.v`, `Verilog_Files/rtl/arinc429_rx.v`).
- `Verilog_Files/tb/`: Verification testbench harness (`Verilog_Files/tb/tb_arinc429_loopback.v`).
- `eSim_Project_Files/ARINC_429/`: eSim 2.6 project, KiCad schematic, netlists, and simulation settings (`ARINC_429.proj`, `ARINC_429.kicad_sch`, `ARINC_429.cir`, `ARINC_429.cir.out`, `ARINC_429.net`, `analysis`, `.spiceinit`). Original module and schematic filenames are preserved unmodified so the `.cir.out` netlists and schematics open consistently.
- `waveforms/`: Original schematic capture and Ngspice simulation waveform PNGs (`clk.png`, `Physical Layer1.png`, `Physical Layer2.png`, `Physical Layer3.png`, `reset.png`, `RX Verification.png`, `Schematic.png`, `TX Handshaking.png`).

## Verification

- **RTL testbench (`tb_arinc429_loopback.v` in original workspace):** Self-checking testbench defining 12 test cases covering reset/idle, `100 kbps` and `12.5 kbps` transmission, field reconstruction, odd parity checking, all-zero / all-one / alternating payloads, back-to-back word gap enforcement, busy/`tx_start` contention, external odd-parity corruption (`parity_error=1, rx_valid=0`), and illegal simultaneous `rx_pos & rx_neg` injection (`frame_error=1`); no standalone Icarus log file was retained in the workspace.
- **Mixed-signal eSim/Ngspice simulation (`3 ms` transient, `sim_run_full.log`: `74,992` data rows):** Verified with `ARINC_429.cir.out` at `1 MHz` clock (`100 kbps` BPRZ) and captured in `waveforms/` showing periodic `tx_busy`/`tx_done` handshaking, clean BPRZ complementary `tx_pos` and `tx_neg` differential signaling (`Physical Layer1`–`3.png`), `rx_valid` pulses on completed frames, and `parity_error=0` / `frame_error=0` throughout the run.

## Limitations

- Physical-layer signaling in the active eSim schematic (`ARINC_429.kicad_sch`) is modeled with logical `0–5 V` complementary `tx_pos`/`tx_neg` pulses across `dac_bridge_2`/`adc_bridge_2`, not physical `+/-10 V` ARINC 429 avionics line-driver hardware or twisted-pair cable analog testing (a separate external SPICE deck in the original workspace referenced missing `.sub` subcircuit files and was excluded).
- `ARINC_429.kicad_sch` ties `rate_sel` via shared stimuli and leaves `tx_label`, `tx_sdi`, `tx_data`, `tx_ssm`, and decoded `rx_*` word buses unconnected, monitoring handshake/error flags and `tx_pos`/`tx_neg`.
- `eSim_Project_Files/ARINC_429/.spiceinit` references the Windows path `C:/FOSSEE/eSim2.6/tools/nghdl/install_dir/lib/ngspice/Ngveri.cm`; recompile `arinc429_tx` and `arinc429_rx` with NgVeri on other setups.
