# dpdlf420 — Digital Phase-Frequency Detector (PFD) and PI Loop Filter

## Description

All-Digital PLL (ADPLL) core combining a synchronous self-resetting UP/DN Phase-Frequency Detector (PFD) with a damped proportional-integral (PI) loop filter. Outputs an 8-bit tuning word (`ctrl_word`) along with phase error magnitude/sign and lock indicator. Paired in eSim with a phase-continuous analog VCO (`f_vco = 0.65 + 0.39 * Vtune MHz`, locking near `Vtune = 0.90 V`, `ctrl_word = 128`).

> **Acronym:** `dpdlf420` (top-level module: `dpd_loop_filter`)

## Block Diagram

![Digital Phase-Frequency Detector (PFD) and PI Loop Filter Block Diagram](05_DPD_Loop_Filter_block_diagram.png)

*(Vector source also included: [`05_DPD_Loop_Filter_block_diagram.svg`](05_DPD_Loop_Filter_block_diagram.svg))*

## Pin / Port Summary

| Port | Direction | Width (bits) | Description |
| --- | :---: | :---: | --- |
| `clk_sys` | Input | 1 | Synchronous update clock (20 MHz) |
| `rst` | Input | 1 | Asynchronous active-high reset |
| `clk_ref` | Input | 1 | Reference clock input |
| `clk_fb` | Input | 1 | Feedback clock from VCO |
| `up` | Output | 1 | PFD UP pulse |
| `dn` | Output | 1 | PFD DOWN pulse |
| `ctrl_word` | Output | 8 | PI loop filter tuning word (resets to 48) |
| `phase_err_mag` | Output | 8 | Magnitude of phase error |
| `phase_err_neg` | Output | 1 | Sign of phase error (`1` when negative) |
| `locked` | Output | 1 | Lock-detect status flag |

## Folder Structure

```text
dpdlf420/
├── README.md
├── 05_DPD_Loop_Filter_block_diagram.png
├── 05_DPD_Loop_Filter_block_diagram.svg
├── Verilog Files/
│   ├── dpd_loop_filter.v
│   ├── dpd_loop_filter_cosim_wrap.v
│   └── dpd_loop_filter_tb.v
├── eSim Test Circuit Project Files/
│   ├── 05_DPD_Loop_Filter.proj
│   ├── 05_DPD_Loop_Filter.kicad_sch
│   ├── 05_DPD_Loop_Filter.cir.out
│   ├── 05_DPD_Loop_Filter_schematic.pdf
│   ├── analysis
│   └── dpd_loop_filter
└── Waveforms/
    └── 05_DPD_Loop_Filter_waveforms.png
```

## Verification

- **Standalone Verilog RTL testbench** (`dpd_loop_filter_tb.v` via Icarus Verilog):
  ```text
  PASS: DPD+LF raised ctrl_word from 40 to 118
  ```
- **eSim 2.6 mixed-signal co-simulation** (`d_cosim` / `ivlng` + ngspice):
  - Analysis: `.tran 10n 55u uic`
  - Simulated data rows: `34087`
  - Test notes: Uses `uic` so the phase capacitor starts at zero initial condition.

*(Large raw simulation outputs such as `.raw`, `plot_data_*.txt`, and `sim_out.dat` are omitted to keep the repository lightweight.)*

## Waveforms

![Digital Phase-Frequency Detector (PFD) and PI Loop Filter Waveforms](Waveforms/05_DPD_Loop_Filter_waveforms.png)

## How to Run

### 1. Standalone RTL Testbench
```bash
cd "Verilog Files"
iverilog -o dpd_loop_filter_tb.vvp dpd_loop_filter.v dpd_loop_filter_tb.v
vvp dpd_loop_filter_tb.vvp
```

### 2. eSim Mixed-Signal Simulation
Open `eSim Test Circuit Project Files/05_DPD_Loop_Filter.proj` in **eSim 2.6** (which uses `d_cosim` with Icarus Verilog `ivlng` via `dpd_loop_filter_cosim_wrap.v`) and run the transient simulation (`.tran 10n 55u uic`). If recompiling the co-simulation module:
```bash
iverilog -o "dpd_loop_filter" "Verilog Files/dpd_loop_filter.v" "Verilog Files/dpd_loop_filter_cosim_wrap.v"
```

## Contact

- **Author:** Geethanjali Gurugubelli
- **GitHub:** [@geethanjali-gurugubelli](https://github.com/geethanjali-gurugubelli)