# pwmeas2213 — Programmable Pulse Width Measurement IP

## Description

Digital pulse-width measurement block featuring a 2-FF input synchronizer, selectable active polarity (`pol_sel`), 3-sample glitch filter with glitch rejection flag (`glitch_rej`), programmable prescaler (`/1`, `/2`, `/4`, `/8` via `presc_sel`), 8-bit latched pulse-width output (`pulse_width`), and programmable min/max threshold range alarm (`range_alarm`). Paired in eSim with an analog comparator front-end (`0.9 V` threshold) fed with a noisy pulse train containing a 30 ns glitch plus narrow, valid, and wide pulses.

> **Acronym:** `pwmeas2213` (top-level module: `prog_pwm_meas`)

## Block Diagram

![Programmable Pulse Width Measurement IP Block Diagram](08_Prog_PWM_Meas_block_diagram.png)

*(Vector source also included: [`08_Prog_PWM_Meas_block_diagram.svg`](08_Prog_PWM_Meas_block_diagram.svg))*

## Pin / Port Summary

| Port | Direction | Width (bits) | Description |
| --- | :---: | :---: | --- |
| `clk` | Input | 1 | System clock (50 MHz, 20 ns period) |
| `rst` | Input | 1 | Asynchronous active-high reset |
| `pwm_in` | Input | 1 | Input pulse signal from comparator front-end |
| `pol_sel` | Input | 1 | Polarity select (`0`: active-high, `1`: active-low) |
| `presc_sel` | Input | 2 | Prescaler select (`00`: /1, `01`: /2, `10`: /4, `11`: /8) |
| `min_thresh` | Input | 8 | Minimum valid pulse-width count threshold |
| `max_thresh` | Input | 8 | Maximum valid pulse-width count threshold |
| `pwm_filt` | Output | 1 | Synchronized and glitch-filtered pulse signal |
| `measuring` | Output | 1 | High while pulse width counting is active |
| `pulse_width` | Output | 8 | Latched 8-bit pulse width measurement |
| `meas_valid` | Output | 1 | Single-cycle strobe when `pulse_width` updates |
| `glitch_rej` | Output | 1 | Pulse asserted when a short glitch is rejected |
| `range_alarm` | Output | 1 | High if measured width is outside `[min_thresh, max_thresh]` |

## Folder Structure

```text
pwmeas2213/
├── README.md
├── 08_Prog_PWM_Meas_block_diagram.png
├── 08_Prog_PWM_Meas_block_diagram.svg
├── Verilog Files/
│   ├── prog_pwm_meas.v
│   ├── prog_pwm_meas_cosim_wrap.v
│   └── prog_pwm_meas_tb.v
├── eSim Test Circuit Project Files/
│   ├── 08_Prog_PWM_Meas.proj
│   ├── 08_Prog_PWM_Meas.kicad_sch
│   ├── 08_Prog_PWM_Meas.cir.out
│   ├── 08_Prog_PWM_Meas_schematic.pdf
│   ├── analysis
│   └── prog_pwm_meas
└── Waveforms/
    └── 08_Prog_PWM_Meas_waveforms.png
```

## Verification

- **Standalone Verilog RTL testbench** (`prog_pwm_meas_tb.v` via Icarus Verilog):
  ```text
  PASS: valid=3 glitch=1 alarm=2
  ```
- **eSim 2.6 mixed-signal co-simulation** (`d_cosim` / `ivlng` + ngspice):
  - Analysis: `.tran 2n 5.8u`
  - Simulated data rows: `8132`
  - Test notes: Prescaler `/1`, window `[10..55]` cycles (200 ns–1100 ns), active-high polarity.

*(Large raw simulation outputs such as `.raw`, `plot_data_*.txt`, and `sim_out.dat` are omitted to keep the repository lightweight.)*

## Waveforms

![Programmable Pulse Width Measurement IP Waveforms](Waveforms/08_Prog_PWM_Meas_waveforms.png)

## How to Run

### 1. Standalone RTL Testbench
```bash
cd "Verilog Files"
iverilog -o prog_pwm_meas_tb.vvp prog_pwm_meas.v prog_pwm_meas_tb.v
vvp prog_pwm_meas_tb.vvp
```

### 2. eSim Mixed-Signal Simulation
Open `eSim Test Circuit Project Files/08_Prog_PWM_Meas.proj` in **eSim 2.6** (which uses `d_cosim` with Icarus Verilog `ivlng` via `prog_pwm_meas_cosim_wrap.v`) and run the transient simulation (`.tran 2n 5.8u`). If recompiling the co-simulation module:
```bash
iverilog -o "prog_pwm_meas" "Verilog Files/prog_pwm_meas.v" "Verilog Files/prog_pwm_meas_cosim_wrap.v"
```

## Contact

- **Author:** Geethanjali Gurugubelli
- **GitHub:** [@geethanjali-gurugubelli](https://github.com/geethanjali-gurugubelli)