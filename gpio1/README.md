# gpio1 - 1-bit GPIO Cell

A 1-bit General Purpose Input/Output (GPIO) cell written in Verilog for eSim. It is small (8 ports), so it fits easily in a KiCad/eSim symbol. A direction input decides whether the pin works as an output or as an input.

## Block Diagram

![GPIO block diagram](block_diagram.png)

## Ports

| Port | Direction | Width | Description |
|------|-----------|-------|-------------|
| clk | input | 1 | Clock, all logic works on the rising edge |
| reset | input | 1 | Active-high synchronous reset |
| direction | input | 1 | 1 = pin is an output, 0 = pin is an input |
| data_in | input | 1 | Value to drive on the pin when direction = 1 |
| gpio_in | input | 1 | Value read from the external pin |
| gpio_out | output | 1 | Value driven to the external pin (out_reg AND dir_reg) |
| gpio_oe | output | 1 | Output enable, follows the direction register |
| data_out | output | 1 | Synchronised pin value, valid when direction = 0 |

## How it works

- `direction` and `data_in` are registered on every rising clock edge (`dir_reg`, `out_reg`).
- `gpio_oe = dir_reg`, so the output is enabled only in output mode.
- `gpio_out = out_reg & dir_reg`, so the pin is driven only in output mode.
- `gpio_in` passes through a 2-flip-flop synchroniser (`sync1`, `sync2`) to avoid metastability.
- `data_out = sync2 & ~dir_reg`, so the input value is shown only in input mode.
- On `reset = 1`, all registers are cleared to 0 (input mode).

## Folder contents

| Folder / File | Description |
|---------------|-------------|
| verilog/gpio_cell.v | GPIO cell RTL |
| verilog/gpio_makerchip.v | Makerchip version of the design |
| verilog/tb_gpio_cell.v | Testbench |
| esim_project/ | eSim project files (GPIO.proj, schematic, netlist) |
| block_diagram.png | Block diagram |

## How to run in eSim

1. Open eSim and open the project in `esim_project/`.
2. Go to the Verilog / NgVeri tab and add `gpio_cell.v` and the testbench.
3. Run the simulation and view the waveforms.

## Simulation result

![GPIO simulation](esim_project/CORRECTGPIOSIMULATION.png)

## Contact

Shaik Yasmin, Rajiv Gandhi University Of Knowledge And 
Technologies Nuzvid
