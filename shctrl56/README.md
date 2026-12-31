# shctrl56 — Sample-and-Hold Controller (Break-Before-Make)

## Description

Sample-and-hold timing controller FSM (`ACQ -> GUARD1 -> HOLD -> SOC -> WAIT_EOC -> GUARD2 -> ACQ`) guaranteeing break-before-make non-overlapping switch control between track and hold phases. Supports programmable acquisition duration via `acq_sel[1:0]` (4, 8, 12, or 16 clock cycles). Paired with an eSim mixed-signal RC track/hold circuit (`Ron = 50 Ohm`, `Ch = 50 pF`, `Rleak = 1.5 MOhm`) and a delayed ADC end-of-conversion pulse generator.

> **Acronym:** `shctrl56` (top-level module: `sh_controller`)

## Block Diagram

![Sample-and-Hold Controller (Break-Before-Make) Block Diagram](04_SH_Controller_block_diagram.png)

*(Vector source also included: [`04_SH_Controller_block_diagram.svg`](04_SH_Controller_block_diagram.svg))*

## Pin / Port Summary

| Port | Direction | Width (bits) | Description |
| --- | :---: | :---: | --- |
| `clk` | Input | 1 | System clock (10 MHz in test circuit) |
| `rst` | Input | 1 | Asynchronous active-high reset |
| `eoc` | Input | 1 | Downstream ADC end-of-conversion signal |
| `acq_sel` | Input | 2 | Acquisition time select (`00`: 4, `01`: 8, `10`: 12, `11`: 16 cycles) |
| `sw_track` | Output | 1 | Track switch control (active-high, non-overlapping with `sw_hold`) |
| `sw_hold` | Output | 1 | Hold switch control (active-high, non-overlapping with `sw_track`) |
| `soc_adc` | Output | 1 | Start-of-conversion pulse for downstream ADC |
| `state_out` | Output | 3 | Encoded current FSM state (0–5) |

## Folder Structure

```text
shctrl56/
├── README.md
├── 04_SH_Controller_block_diagram.png
├── 04_SH_Controller_block_diagram.svg
├── Verilog Files/
│   ├── sh_controller.v
│   ├── sh_controller_cosim_wrap.v
│   └── sh_controller_tb.v
├── eSim Test Circuit Project Files/
│   ├── 04_SH_Controller.proj
│   ├── 04_SH_Controller.kicad_sch
│   ├── 04_SH_Controller.cir.out
│   ├── 04_SH_Controller_schematic.pdf
│   ├── analysis
│   └── sh_controller
└── Waveforms/
    └── 04_SH_Controller_waveforms.png
```

## Verification

- **Standalone Verilog RTL testbench** (`sh_controller_tb.v` via Icarus Verilog):
  ```text
  PASS: zero switch overlap verified
  ```
- **eSim 2.6 mixed-signal co-simulation** (`d_cosim` / `ivlng` + ngspice):
  - Analysis: `.tran 2n 8.0u`
  - Simulated data rows: `5356`
  - Test notes: 180 kHz analog sine (0.2 V–1.6 V) with `acq_sel = 2'b01` (800 ns track) and 1.4 us conversion delay.

*(Large raw simulation outputs such as `.raw`, `plot_data_*.txt`, and `sim_out.dat` are omitted to keep the repository lightweight.)*

## Waveforms

![Sample-and-Hold Controller (Break-Before-Make) Waveforms](Waveforms/04_SH_Controller_waveforms.png)

## How to Run

### 1. Standalone RTL Testbench
```bash
cd "Verilog Files"
iverilog -o sh_controller_tb.vvp sh_controller.v sh_controller_tb.v
vvp sh_controller_tb.vvp
```

### 2. eSim Mixed-Signal Simulation
Open `eSim Test Circuit Project Files/04_SH_Controller.proj` in **eSim 2.6** (which uses `d_cosim` with Icarus Verilog `ivlng` via `sh_controller_cosim_wrap.v`) and run the transient simulation (`.tran 2n 8.0u`). If recompiling the co-simulation module:
```bash
iverilog -o "sh_controller" "Verilog Files/sh_controller.v" "Verilog Files/sh_controller_cosim_wrap.v"
```

## Contact

- **Author:** Geethanjali Gurugubelli
- **GitHub:** [@geethanjali-gurugubelli](https://github.com/geethanjali-gurugubelli)