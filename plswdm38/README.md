# Pulse Width Measurement Unit (`plswdm38`)

## Description

`plswdm38` is a synchronous digital pulse width measurement unit with **3 input bits** (`clk`, `rst`, `pulse_in`) and **8 output bits** (`width_out[7:0]`). It detects rising and falling edges of `pulse_in` by comparing it with its one-cycle delayed copy (`pulse_in_d`):

- **Rising edge:** initializes the 8-bit counter to `8'd1`.
- **Pulse high:** increments the counter on each clock cycle, saturating at `8'd255`.
- **Falling edge:** latches the measured count onto `width_out[7:0]` and clears the counter.

Reset (`rst`) is asynchronous and active-high.

## Block Diagram

![Block Diagram](./block_diagram.png)

## Pin Description

| Signal | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | Rising-edge sampling clock |
| `rst` | Input | 1 | Asynchronous active-high reset |
| `pulse_in` | Input | 1 | Input digital pulse to measure |
| `width_out` | Output | 8 | Measured high-pulse duration in clock cycles (saturates at 255) |

## Folder Structure

- `eSim Test Circuit Project Files/` — KiCad/eSim schematic, netlist (`.cir`, `.cir.out`), analysis settings, and simulation plot data (`plot_data_v.txt`, `plot_data_i.txt`) for `pulse_width_project_Real`
- `Verilog Files/` — Verilog RTL (`pulse_width_measure.v`) and testbench (`tb_pulse_width_measure.v`)
- `Waveforms/` — eSim simulation waveform capture
- `block_diagram.png` — Block diagram of the IP

## Simulation Waveform

![eSim Waveform](./Waveforms/pulse_width_measurement.png)
