# adccal1327 — ADC Interface with Two-Point Digital Calibration

## Description

ADC digital interface and foreground two-point calibration block that corrects both offset and gain errors. With `cal_mode = 1`, `cal_pt = 0` latches `offset_reg = raw_code` (`Vin = 0`), and `cal_pt = 1` runs a sequential restoring divider to compute `gain_q8 = round((255 * 256) / (fs_raw - offset_reg))`. In normal mode (`cal_mode = 0`), outputs `clamp(((raw_code - offset_reg) * gain_q8 + 128) >>> 8, 0, 255)`. Tested in eSim against a non-ideal ADC with +12 LSB offset and -15% gain error (slope 0.85).

> **Acronym:** `adccal1327` (top-level module: `adc_intf_cal`)

## Block Diagram

![ADC Interface with Two-Point Digital Calibration Block Diagram](07_ADC_Intf_Cal_block_diagram.png)

*(Vector source also included: [`07_ADC_Intf_Cal_block_diagram.svg`](07_ADC_Intf_Cal_block_diagram.svg))*

## Pin / Port Summary

| Port | Direction | Width (bits) | Description |
| --- | :---: | :---: | --- |
| `clk` | Input | 1 | System clock (50 MHz) |
| `rst` | Input | 1 | Asynchronous active-high reset |
| `adc_valid` | Input | 1 | Valid strobe from ADC (10 MSPS in test circuit) |
| `cal_mode` | Input | 1 | `1` for foreground calibration, `0` for normal correction |
| `cal_pt` | Input | 1 | Calibration point (`0`: zero-scale, `1`: full-scale) |
| `raw_code` | Input | 8 | Uncalibrated raw ADC sample |
| `cal_code` | Output | 8 | Offset- and gain-corrected 8-bit output code |
| `cal_valid` | Output | 1 | Strobe indicating updated `cal_code` |
| `cal_done` | Output | 1 | High after Q8 gain computation finishes |
| `offset_reg` | Output | 8 | Captured zero-scale offset code |
| `gain_q8` | Output | 9 | Computed Q8 gain factor (resets to 256 = 1.0x) |

## Folder Structure

```text
adccal1327/
├── README.md
├── 07_ADC_Intf_Cal_block_diagram.png
├── 07_ADC_Intf_Cal_block_diagram.svg
├── Verilog Files/
│   ├── adc_intf_cal.v
│   ├── adc_intf_cal_cosim_wrap.v
│   └── adc_intf_cal_tb.v
├── eSim Test Circuit Project Files/
│   ├── 07_ADC_Intf_Cal.proj
│   ├── 07_ADC_Intf_Cal.kicad_sch
│   ├── 07_ADC_Intf_Cal.cir.out
│   ├── 07_ADC_Intf_Cal_schematic.pdf
│   ├── analysis
│   └── adc_intf_cal
└── Waveforms/
    └── 07_ADC_Intf_Cal_waveforms.png
```

## Verification

- **Standalone Verilog RTL testbench** (`adc_intf_cal_tb.v` via Icarus Verilog):
  ```text
  PASS: offset=12 gain_q8=301 midscale_cal=127
  ```
- **eSim 2.6 mixed-signal co-simulation** (`d_cosim` / `ivlng` + ngspice):
  - Analysis: `.tran 5n 6.3u`
  - Simulated data rows: `8848`
  - Test notes: Zero-cal (0–0.22 us), full-scale cal (0.22–1.0 us), then normal linear ramp 0–2.55 V (1.0–6.2 us).

*(Large raw simulation outputs such as `.raw`, `plot_data_*.txt`, and `sim_out.dat` are omitted to keep the repository lightweight.)*

## Waveforms

![ADC Interface with Two-Point Digital Calibration Waveforms](Waveforms/07_ADC_Intf_Cal_waveforms.png)

## How to Run

### 1. Standalone RTL Testbench
```bash
cd "Verilog Files"
iverilog -o adc_intf_cal_tb.vvp adc_intf_cal.v adc_intf_cal_tb.v
vvp adc_intf_cal_tb.vvp
```

### 2. eSim Mixed-Signal Simulation
Open `eSim Test Circuit Project Files/07_ADC_Intf_Cal.proj` in **eSim 2.6** (which uses `d_cosim` with Icarus Verilog `ivlng` via `adc_intf_cal_cosim_wrap.v`) and run the transient simulation (`.tran 5n 6.3u`). If recompiling the co-simulation module:
```bash
iverilog -o "adc_intf_cal" "Verilog Files/adc_intf_cal.v" "Verilog Files/adc_intf_cal_cosim_wrap.v"
```

## Contact

- **Author:** Geethanjali Gurugubelli
- **GitHub:** [@geethanjali-gurugubelli](https://github.com/geethanjali-gurugubelli)