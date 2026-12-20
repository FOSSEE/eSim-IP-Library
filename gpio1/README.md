# gpio1 - 1-bit GPIO Cell

## Description
GPIO stands for General-Purpose Input/Output. A GPIO pin can either read an outside signal or drive one, depending on a direction control. GPIO controllers are used in microcontrollers and SoCs to connect the chip to switches, LEDs, sensors and other devices.

This IP is a 1-bit GPIO cell written in Verilog for eSim. It has only 8 ports, so it fits easily in a KiCad/eSim symbol. Wider GPIO ports are built by repeating the cell.

The cell works in two modes:

- **Output mode** (`direction = 1`): `gpio_oe = 1` and `gpio_out` follows `data_in`.
- **Input mode** (`direction = 0`): `gpio_oe = 0` and `data_out` follows `gpio_in`.

A high `reset` puts the cell into a known starting state.

## How It Works
All inputs are registered on the rising clock edge, and the outputs are formed from the registered values:

```
gpio_oe  = dir_reg
gpio_out = out_reg  & dir_reg
data_out = sync2    & ~dir_reg
```

The outside pin value `gpio_in` passes through a two-flip-flop synchroniser (`sync1`, `sync2`). The input path therefore has a latency of 2 clock cycles. The output path and the direction have a latency of 1 clock cycle.

## Block Diagram

![Block diagram](block_diagram_gpio.png)

## Ports

| Direction | Port | Description |
|-----------|------|-------------|
| Input | `clk` | Clock |
| Input | `reset` | Active-high synchronous reset; puts the cell in a known state |
| Input | `direction` | Selects mode: 1 = output, 0 = input |
| Input | `data_in` | Data to drive in output mode |
| Input | `gpio_in` | Outside signal read in input mode |
| Output | `gpio_out` | Pin output, follows `data_in` in output mode |
| Output | `gpio_oe` | Output enable, changes with the mode |
| Output | `data_out` | Follows `gpio_in` in input mode |

## Folder Structure

```
gpio1/
├── README.md
├── block_diagram.png         eSim test circuit
├── block_diagram_gpio.png    IP block diagram
├── esim_project/             eSim test circuit project files
└── verilog/                  Verilog design and testbenches
```

## Verilog Files

| File | Purpose |
|------|---------|
| `gpio_cell.v` | 1-bit GPIO cell (the IP) |
| `tb_gpio_cell.v` | Self-checking testbench: reset, output mode, input mode with its 2-clock latency, direction change input -> output -> input, and reset during operation |
| `gpio_makerchip.v` | The same cell with a Makerchip top module, driven from the cycle counter (output 1, output 0, input 1, input 0 and the mode switches) |

## eSim Test Circuit
Pulse sources drive the `clk`, `reset`, `direction`, `data_in` and `gpio_in` pins through ADC bridges. The clock is a 1 kHz input. The `direction` input is toggled during the run so that the cell switches between output and input mode. The outputs are plotted.

## Simulation Result

| Signal | What it shows |
|--------|---------------|
| Clock | 1 kHz clock input |
| `direction` | Selects input or output mode |
| `gpio_oe` | Changes with the selected mode |
| `gpio_out` / `data_out` | Follow the mode |

The output and input paths switch correctly when the direction changes.

**Next test:** run more combinations of GPIO modes.

## Author
Shaik Yasmin, RGUKT Nuzvid
eSim Digital IP Design Internship 2026, FOSSEE, IIT Bombay
Mentor: Ms. Shanthi Priya K
