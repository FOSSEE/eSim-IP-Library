# dagc67 — Digital Automatic Gain Control (AGC) Controller

## Description

Digital Automatic Gain Control (AGC) controller driven by a 4-bit quantized envelope code (`env_code`). Implements a dead-zone target window (`[7..10]`, ~0.9 V–1.15 V) with fast attack on overload (`env_code >= 13`, step down by 2), moderate attack above target (step down by 1), and slower recovery/decay below target (wait 1 cycle between steps up). Paired with an eSim mixed-signal dB-linear VGA, precision rectifier + RC envelope detector, and 4-bit envelope ADC.

> **Acronym:** `dagc67` (top-level module: `digital_agc_ctrl`)

## Block Diagram

![Digital Automatic Gain Control (AGC) Controller Block Diagram](02_Digital_AGC_block_diagram.png)

*(Vector source also included: [`02_Digital_AGC_block_diagram.svg`](02_Digital_AGC_block_diagram.svg))*

## Pin / Port Summary

| Port | Direction | Width (bits) | Description |
| --- | :---: | :---: | --- |
| `clk` | Input | 1 | AGC update clock (100 kHz in test circuit) |
| `rst` | Input | 1 | Asynchronous active-high reset |
| `env_code` | Input | 4 | Quantized signal envelope code from rectifier/ADC |
| `gain_code` | Output | 4 | Gain control word driving the VGA (0–15) |
| `locked` | Output | 1 | High when `env_code` lies within target window `[7..10]` |
| `attack` | Output | 1 | High during gain reduction steps |
| `decay` | Output | 1 | High during gain recovery steps |

## Folder Structure

```text
dagc67/
├── README.md
├── 02_Digital_AGC_block_diagram.png
├── 02_Digital_AGC_block_diagram.svg
├── Verilog Files/
│   ├── digital_agc_ctrl.v
│   ├── digital_agc_ctrl_cosim_wrap.v
│   └── digital_agc_ctrl_tb.v
├── eSim Test Circuit Project Files/
│   ├── 02_Digital_AGC.proj
│   ├── 02_Digital_AGC.kicad_sch
│   ├── 02_Digital_AGC.cir.out
│   ├── 02_Digital_AGC_schematic.pdf
│   ├── analysis
│   └── digital_agc_ctrl
└── Waveforms/
    └── 02_Digital_AGC_waveforms.png
```

## Verification

- **Standalone Verilog RTL testbench** (`digital_agc_ctrl_tb.v` via Icarus Verilog):
  ```text
  PASS: AGC gain=1 attack/decay/lock verified
  ```
- **eSim 2.6 mixed-signal co-simulation** (`d_cosim` / `ivlng` + ngspice):
  - Analysis: `.tran 250n 600u`
  - Simulated data rows: `4067`
  - Test notes: 100 kHz amplitude-stepped input bursts: weak (0.12 V) → strong (0.95 V) → medium-weak (0.24 V).

*(Large raw simulation outputs such as `.raw`, `plot_data_*.txt`, and `sim_out.dat` are omitted to keep the repository lightweight.)*

## Waveforms

![Digital Automatic Gain Control (AGC) Controller Waveforms](Waveforms/02_Digital_AGC_waveforms.png)

## How to Run

### 1. Standalone RTL Testbench
```bash
cd "Verilog Files"
iverilog -o digital_agc_ctrl_tb.vvp digital_agc_ctrl.v digital_agc_ctrl_tb.v
vvp digital_agc_ctrl_tb.vvp
```

### 2. eSim Mixed-Signal Simulation
Open `eSim Test Circuit Project Files/02_Digital_AGC.proj` in **eSim 2.6** (which uses `d_cosim` with Icarus Verilog `ivlng` via `digital_agc_ctrl_cosim_wrap.v`) and run the transient simulation (`.tran 250n 600u`). If recompiling the co-simulation module:
```bash
iverilog -o "digital_agc_ctrl" "Verilog Files/digital_agc_ctrl.v" "Verilog Files/digital_agc_ctrl_cosim_wrap.v"
```

## Contact

- **Author:** Geethanjali Gurugubelli
- **GitHub:** [@geethanjali-gurugubelli](https://github.com/geethanjali-gurugubelli)