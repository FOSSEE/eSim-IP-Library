# fllctrl821 — Frequency-Locked Loop (FLL) Controller

## Description

Digital Frequency-Locked Loop (FLL) controller that synchronizes an external oscillator (`osc_in`), counts its rising edges within a fixed 4 us gate window (`200` cycles at `50 MHz`), compares against a programmable 5-bit `target_cnt`, and updates an 8-bit VCO control word (`ctrl_code`) proportionally. Paired in eSim with an analog tunable oscillator and a mid-simulation target frequency step.

> **Acronym:** `fllctrl821` (top-level module: `fll_controller`)

## Block Diagram

![Frequency-Locked Loop (FLL) Controller Block Diagram](06_FLL_Controller_block_diagram.png)

*(Vector source also included: [`06_FLL_Controller_block_diagram.svg`](06_FLL_Controller_block_diagram.svg))*

## Pin / Port Summary

| Port | Direction | Width (bits) | Description |
| --- | :---: | :---: | --- |
| `clk_sys` | Input | 1 | System clock (50 MHz) |
| `rst` | Input | 1 | Asynchronous active-high reset |
| `osc_in` | Input | 1 | Feedback oscillator input |
| `target_cnt` | Input | 5 | Target edge count per 4 us gate window |
| `gate_en` | Output | 1 | Gate measurement window enable |
| `meas_cnt` | Output | 5 | Measured oscillator edge count in last window |
| `ctrl_code` | Output | 8 | 8-bit VCO frequency control word (resets to 32) |
| `err_neg` | Output | 1 | Sign of frequency error |
| `err_mag` | Output | 5 | Magnitude of frequency error |
| `locked` | Output | 1 | Lock-detect status flag |

## Folder Structure

```text
fllctrl821/
├── README.md
├── 06_FLL_Controller_block_diagram.png
├── 06_FLL_Controller_block_diagram.svg
├── Verilog Files/
│   ├── fll_controller.v
│   ├── fll_controller_cosim_wrap.v
│   └── fll_controller_tb.v
├── eSim Test Circuit Project Files/
│   ├── 06_FLL_Controller.proj
│   ├── 06_FLL_Controller.kicad_sch
│   ├── 06_FLL_Controller.cir.out
│   ├── 06_FLL_Controller_schematic.pdf
│   ├── analysis
│   └── fll_controller
└── Waveforms/
    └── 06_FLL_Controller_waveforms.png
```

## Verification

- **Standalone Verilog RTL testbench** (`fll_controller_tb.v` via Icarus Verilog):
  ```text
  PASS: FLL measured 8 edges and locked
  ```
- **eSim 2.6 mixed-signal co-simulation** (`d_cosim` / `ivlng` + ngspice):
  - Analysis: `.tran 10n 76u uic`
  - Simulated data rows: `90137`
  - Test notes: Target steps from `target_cnt = 8` (2.00 MHz, 0–36 us) to `target_cnt = 14` (3.50 MHz, 36–76 us). Uses `uic`.

*(Large raw simulation outputs such as `.raw`, `plot_data_*.txt`, and `sim_out.dat` are omitted to keep the repository lightweight.)*

## Waveforms

![Frequency-Locked Loop (FLL) Controller Waveforms](Waveforms/06_FLL_Controller_waveforms.png)

## How to Run

### 1. Standalone RTL Testbench
```bash
cd "Verilog Files"
iverilog -o fll_controller_tb.vvp fll_controller.v fll_controller_tb.v
vvp fll_controller_tb.vvp
```

### 2. eSim Mixed-Signal Simulation
Open `eSim Test Circuit Project Files/06_FLL_Controller.proj` in **eSim 2.6** (which uses `d_cosim` with Icarus Verilog `ivlng` via `fll_controller_cosim_wrap.v`) and run the transient simulation (`.tran 10n 76u uic`). If recompiling the co-simulation module:
```bash
iverilog -o "fll_controller" "Verilog Files/fll_controller.v" "Verilog Files/fll_controller_cosim_wrap.v"
```

## Contact

- **Author:** Geethanjali Gurugubelli
- **GitHub:** [@geethanjali-gurugubelli](https://github.com/geethanjali-gurugubelli)