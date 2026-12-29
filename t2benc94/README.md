# t2benc94 — 3-Bit Thermometer-to-Binary Encoder with Bubble-Error Detection

## Description

Registered 3-bit thermometer-to-binary encoder (`therm[6:0]` to `bin_out[2:0]`) using a ones-count architecture that inherently suppresses single-bubble errors. Also detects non-monotonic thermometer codes and flags `bubble_err`. Paired with an eSim 3-bit Flash ADC test circuit featuring an 8-resistor ladder (`8 x 1 kOhm`, `Vref = 1.6 V`) and 7 analog comparators.

> **Acronym:** `t2benc94` (top-level module: `therm_to_bin_3b`)

## Block Diagram

![3-Bit Thermometer-to-Binary Encoder with Bubble-Error Detection Block Diagram](03_Flash_ADC_T2B_block_diagram.png)

*(Vector source also included: [`03_Flash_ADC_T2B_block_diagram.svg`](03_Flash_ADC_T2B_block_diagram.svg))*

## Pin / Port Summary

| Port | Direction | Width (bits) | Description |
| --- | :---: | :---: | --- |
| `clk` | Input | 1 | Sampling clock (20 MHz in test circuit) |
| `rst` | Input | 1 | Asynchronous active-high reset |
| `therm` | Input | 7 | 7-bit thermometer code from flash comparators |
| `bin_out` | Output | 3 | Encoded binary output (0–7) |
| `bubble_err` | Output | 1 | High when a `0` appears below a `1` in `therm` |

## Folder Structure

```text
t2benc94/
├── README.md
├── 03_Flash_ADC_T2B_block_diagram.png
├── 03_Flash_ADC_T2B_block_diagram.svg
├── Verilog Files/
│   ├── therm_to_bin_3b.v
│   ├── therm_to_bin_3b_cosim_wrap.v
│   └── therm_to_bin_3b_tb.v
├── eSim Test Circuit Project Files/
│   ├── 03_Flash_ADC_T2B.proj
│   ├── 03_Flash_ADC_T2B.kicad_sch
│   ├── 03_Flash_ADC_T2B.cir.out
│   ├── 03_Flash_ADC_T2B_schematic.pdf
│   ├── analysis
│   └── therm_to_bin_3b
└── Waveforms/
    └── 03_Flash_ADC_T2B_waveforms.png
```

## Verification

- **Standalone Verilog RTL testbench** (`therm_to_bin_3b_tb.v` via Icarus Verilog):
  ```text
  PASS: all 8 codes + bubble suppression verified
  ```
- **eSim 2.6 mixed-signal co-simulation** (`d_cosim` / `ivlng` + ngspice):
  - Analysis: `.tran 2n 3.2u`
  - Simulated data rows: `2603`
  - Test notes: Full-scale analog triangle ramp (0 V → 1.6 V → 0 V) across 0.2 V comparator tap intervals.

*(Large raw simulation outputs such as `.raw`, `plot_data_*.txt`, and `sim_out.dat` are omitted to keep the repository lightweight.)*

## Waveforms

![3-Bit Thermometer-to-Binary Encoder with Bubble-Error Detection Waveforms](Waveforms/03_Flash_ADC_T2B_waveforms.png)

## How to Run

### 1. Standalone RTL Testbench
```bash
cd "Verilog Files"
iverilog -o therm_to_bin_3b_tb.vvp therm_to_bin_3b.v therm_to_bin_3b_tb.v
vvp therm_to_bin_3b_tb.vvp
```

### 2. eSim Mixed-Signal Simulation
Open `eSim Test Circuit Project Files/03_Flash_ADC_T2B.proj` in **eSim 2.6** (which uses `d_cosim` with Icarus Verilog `ivlng` via `therm_to_bin_3b_cosim_wrap.v`) and run the transient simulation (`.tran 2n 3.2u`). If recompiling the co-simulation module:
```bash
iverilog -o "therm_to_bin_3b" "Verilog Files/therm_to_bin_3b.v" "Verilog Files/therm_to_bin_3b_cosim_wrap.v"
```

## Contact

- **Author:** Geethanjali Gurugubelli
- **GitHub:** [@geethanjali-gurugubelli](https://github.com/geethanjali-gurugubelli)