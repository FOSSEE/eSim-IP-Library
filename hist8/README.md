# hist8 - 8-Bin Histogram Unit

An 8-bin histogram unit written in Verilog for eSim. A histogram counts how many times values fall into each of a number of bins. It is used in image processing (for example to study the brightness of an image) and in statistics and data analysis. This unit receives a stream of 8-bit data samples, assigns each valid sample to one of eight bins, and keeps a count for every bin.

## Block Diagram

![Block diagram](block_diagram_hist.png)

## Ports

Top module: `histogram_top`

| Port | Direction | Width | Description |
|------|-----------|-------|-------------|
| clk | input | 1 | Clock |
| rst_n | input | 1 | Active-low reset |
| clear | input | 1 | Clears all bin counts to zero |
| data_valid | input | 1 | Marks a valid input sample |
| data_in | input | 8 | Input sample |
| rd_addr | input | 3 | Selects the bin to read |
| rd_data | output | 16 | Count of the selected bin |

## How it works

- A valid sample on `data_in` increments the count of its bin.
- The counts are stored inside the unit.
- Counts are read out one bin at a time: the bin is chosen with `rd_addr` (3 bits) and its 16-bit count appears on `rd_data`.
- The `clear` input resets all the counts to zero.

## Test setup

In the eSim schematic, pulse sources drive the clock, reset, clear and data_valid inputs through an ADC bridge, the 8 data bits through a second ADC bridge, and the 3 read-address bits through a third. The 16-bit `rd_data` output is brought back through two DAC bridges to plots. The simulation runs for 30 ms.

## Simulation result

![Simulation](simulation_hist.png)

The waveform shows the input pulses applied to the unit and the `rd_data` outputs changing as samples are counted and different bins are read. The `rd_data` lines respond to the input pattern with the expected stepped behaviour of a counter.

**Conclusion:** the 8-bin histogram unit counts the applied samples and returns the bin counts through the read port in eSim.

**Next test:** test the `clear` input and read every bin.

## Folder contents

| Folder / File | Description |
|---------------|-------------|
| verilog/ | Verilog design and testbench files |
| esim_project/ | eSim project files (schematic, netlist) |
| block_diagram_hist.png | Block diagram (eSim schematic) |
| simulation_hist.png | eSim transient waveform |

## How to run in eSim

1. Open eSim and open the project in `esim_project/`.
2. Add the Verilog files from `verilog/` to the design.
3. Run the transient simulation and view the waveforms.

## Contact

Shaik Yasmin, RGUKT Nuzvid
