# saradc418 — 8-Bit Successive Approximation Register (SAR) ADC Controller

## Description

Digital 8-bit Successive Approximation Register (SAR) ADC controller FSM (`IDLE -> SAMPLE -> CONV -> EOC -> IDLE`) performing binary search from MSB (`bit 7`) down to LSB (`bit 0`). Paired with a mixed-signal eSim test circuit containing a sample-and-hold switch (`S_sh`, `C_sh = 5 pF`), an 8-bit binary DAC (`Vref = 2.56 V`, `10 mV/LSB`), and a comparator with a +0.5 LSB (`5 mV`) mid-tread threshold.

> **Acronym:** `saradc418` (top-level module: `sar_adc_ctrl`)

## Block Diagram

![8-Bit Successive Approximation Register (SAR) ADC Controller Block Diagram](01_SAR_ADC_block_diagram.png)

*(Vector source also included: [`01_SAR_ADC_block_diagram.svg`](01_SAR_ADC_block_diagram.svg))*

## Pin / Port Summary

| Port | Direction | Width (bits) | Description |
| --- | :---: | :---: | --- |
| `clk` | Input | 1 | System clock |
| `rst` | Input | 1 | Asynchronous active-high reset |
| `start` | Input | 1 | Starts a new conversion cycle |
| `comp` | Input | 1 | Analog comparator decision (`1` if `Vin >= Vdac`, else `0`) |
| `sample_en` | Output | 1 | Sample-and-hold switch enable |
| `eoc` | Output | 1 | End-of-conversion strobe |
| `dac_code` | Output | 8 | Trial code driving the internal 8-bit DAC |
| `dout` | Output | 8 | Latched 8-bit conversion result |

## Folder Structure

```text
saradc418/
├── README.md
├── 01_SAR_ADC_block_diagram.png
├── 01_SAR_ADC_block_diagram.svg
├── Verilog Files/
│   ├── sar_adc_ctrl.v
│   ├── sar_adc_ctrl_cosim_wrap.v
│   └── sar_adc_ctrl_tb.v
├── eSim Test Circuit Project Files/
│   ├── 01_SAR_ADC.proj
│   ├── 01_SAR_ADC.kicad_sch
│   ├── 01_SAR_ADC.cir.out
│   ├── 01_SAR_ADC_schematic.pdf
│   ├── analysis
│   └── sar_adc_ctrl
└── Waveforms/
    └── 01_SAR_ADC_waveforms.png
```

## Verification

- **Standalone Verilog RTL testbench** (`sar_adc_ctrl_tb.v` via Icarus Verilog):
  ```text
  PASS: all 5 SAR conversions exact
  ```
- **eSim 2.6 mixed-signal co-simulation** (`d_cosim` / `ivlng` + ngspice):
  - Analysis: `.tran 5n 6.4u`
  - Simulated data rows: `2708`
  - Test notes: Input PWL steps across 0.37 V, 1.28 V, 2.05 V, 0.85 V, and 2.42 V (`Vref = 2.56 V`, `10 mV/LSB`).

*(Large raw simulation outputs such as `.raw`, `plot_data_*.txt`, and `sim_out.dat` are omitted to keep the repository lightweight.)*

## Waveforms

![8-Bit Successive Approximation Register (SAR) ADC Controller Waveforms](Waveforms/01_SAR_ADC_waveforms.png)

## How to Run

### 1. Standalone RTL Testbench
```bash
cd "Verilog Files"
iverilog -o sar_adc_ctrl_tb.vvp sar_adc_ctrl.v sar_adc_ctrl_tb.v
vvp sar_adc_ctrl_tb.vvp
```

### 2. eSim Mixed-Signal Simulation
Open `eSim Test Circuit Project Files/01_SAR_ADC.proj` in **eSim 2.6** (which uses `d_cosim` with Icarus Verilog `ivlng` via `sar_adc_ctrl_cosim_wrap.v`) and run the transient simulation (`.tran 5n 6.4u`). If recompiling the co-simulation module:
```bash
iverilog -o "sar_adc_ctrl" "Verilog Files/sar_adc_ctrl.v" "Verilog Files/sar_adc_ctrl_cosim_wrap.v"
```

## Contact

- **Author:** Geethanjali Gurugubelli
- **GitHub:** [@geethanjali-gurugubelli](https://github.com/geethanjali-gurugubelli)