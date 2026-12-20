# sobel3x3 - Streaming Sobel Edge Detector

A streaming Sobel edge detector written in Verilog for eSim. Sobel finds image edges by measuring the brightness change between neighbouring pixels. Pixels arrive one by one, and the design outputs an edge flag for every complete 3 x 3 window.

## Block Diagram

![Block diagram](block_diagram_sobel.png)

## Ports

| Port | Direction | Width | Description |
|------|-----------|-------|-------------|
| clk | input | 1 | Clock |
| reset | input | 1 | Reset |
| pixel_valid | input | 1 | High when a new pixel is present on the input |
| pixel | input | 4 | 4-bit pixel value |
| out_valid | output | 1 | Pulses once when a full 3 x 3 window is ready |
| magnitude | output | 4 | abs(Gx) + abs(Gy), clipped to 15 |
| edge_out | output | 1 | High when the magnitude is above the threshold (8) |

## How it works

- **Streaming:** pixels arrive one by one. Line buffers hold the two previous rows.
- **3 x 3 window:** the window gives Gx (horizontal change) and Gy (vertical change).
- **Edge output:** abs(Gx) + abs(Gy) is clipped to 15 and compared with the threshold 8.
- **Setup used for testing:** 4-bit pixels and a 4 x 4 test image.

## Simulation result

Test: 50 kHz clock, total run time 1 ms.

![Simulation](simulation.png)

| Signal | What it shows |
|--------|---------------|
| clk | 50 kHz clock, total run time 1 ms |
| out_valid | Pulses once a full 3 x 3 window is ready |
| magnitude | Exceeds the 4-bit range, so it is clipped to 15 |
| edge_out | HIGH: 15 is above the threshold 8, and it holds between valid pulses |

**Conclusion:** the design gives correct valid-window timing and a threshold-based edge flag in eSim.

**Next test:** a flat image, where the expected magnitude is 0 and edge_out is 0.

## Folder contents

| Folder / File | Description |
|---------------|-------------|
| verilog/ | Verilog design and testbench files |
| esim_project/ | eSim project files (schematic, netlist) |
| block_diagram_sobel.png | Block diagram |
| simulation.png | eSim transient waveform |

## How to run in eSim

1. Open eSim and open the project in `esim_project/`.
2. Add the Verilog files from `verilog/` to the design.
3. Run the transient simulation and view the waveforms.

## Contact

Shaik Yasmin, RGUKT Nuzvid
