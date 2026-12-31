# dmactrl118100 — Memory-to-memory DMA controller

The DMA controller moves 32-bit words between two addresses, with one read outstanding at a time. It waits for the read response and for the destination to accept each write before advancing the addresses by four bytes. The memory may assert `rd_data_valid` on the same rising edge as the read handshake or on a later edge. Write data and address remain stable until the destination accepts the transfer.

## Block diagram

![Memory-to-memory DMA controller showing input and output ports](block_diagram.svg)

The suffix counts **118 input bits** and **100 output bits** on the eSim interface, including clocks and control signals. Each bus contributes its full width.

- **Inputs** `clk`, `rst_n`, `start`, `src_addr[31:0]`, `dst_addr[31:0]`, `word_count[15:0]`, `rd_ready`, `rd_data[31:0]`, `rd_data_valid`, `wr_ready`
- **Outputs** `rd_valid`, `rd_addr[31:0]`, `wr_valid`, `wr_addr[31:0]`, `wr_data[31:0]`, `busy`, `done`

## Test circuit

Open the [eSim project](eSim_Project_Files/dmactrl118100/dmactrl118100.proj) in its [project directory](eSim_Project_Files/dmactrl118100/). The [KiCad schematic](eSim_Project_Files/dmactrl118100/dmactrl118100.kicad_sch) maps the simulation nets from the stimulus bank through the ADC bridge, Verilog model and DAC bridge to the probes. The symbols group the source and measurement channels. The [Ngspice deck](eSim_Project_Files/dmactrl118100/dmactrl118100.cir.out) defines the actual waveforms and bridge parameters. Use this deck directly for simulation. Regenerating a netlist from the schematic alone will omit the stimulus definitions.

1. In eSim 2.6 with FOSSEE’s NgVeri-enabled Ngspice 45, build and install [`dmactrl118100.v`](Verilog_Files/dmactrl118100.v) as model `dmactrl118100`. This self-contained eSim model wraps the RTL for NgVeri. Compile the standalone RTL separately when testing the core.
2. Run the supplied `.cir.out` in eSim for case 1, or run the three decks from this IP folder using the NgVeri-enabled Ngspice executable.

```bash
cd eSim_Project_Files/dmactrl118100
for deck in dmactrl118100.cir case2.cir case3.cir; do
    ngspice -b "$deck" -o "$deck.log" || exit 1
done
```

## Recorded simulation results

Each row links to the test deck, eSim captures and a JSON record of the expected and observed values. [Evidence](Evidence/) also contains saved input and output plot tables. The captures and JSON records retain the original model name `dma_controller`. The submitted module and decks use `dmactrl118100` with the same signal definitions and stimuli.

| Case | Stimulus | Waveforms | Result |
| --- | --- | --- | --- |
| [1](eSim_Project_Files/dmactrl118100/dmactrl118100.cir) | one-word transfer from 0x00001000 to 0x00002000, read data 0xDEADBEEF | [Input](Evidence/case1/input_signal.png) · [Output](Evidence/case1/output_response.png) | [PASS](Evidence/case1/result.json) |
| [2](eSim_Project_Files/dmactrl118100/case2.cir) | one-word transfer from 0x00001100 to 0x00002100, read data 0x12345678 | [Input](Evidence/case2/input_signal.png) · [Output](Evidence/case2/output_response.png) | [PASS](Evidence/case2/result.json) |
| [3](eSim_Project_Files/dmactrl118100/case3.cir) | one-word transfer from 0x12345678 to 0x87654321, read data 0xA5C35A69 | [Input](Evidence/case3/input_signal.png) · [Output](Evidence/case3/output_response.png) | [PASS](Evidence/case3/result.json) |

## RTL verification

The test copies four words with delayed reads and stalled writes, then checks a zero-length request. The latency regression checks responses delayed by zero, one and four cycles, including write stalls, on both the standalone RTL and the eSim model.

Run `bash Verilog_Files/run_tests.sh` from this directory. The script uses [RTL](Verilog_Files/rtl/dma_controller.v) and [testbenches](Verilog_Files/tb/) with Icarus Verilog, Yosys and Verilator. The tested versions were 12.0, 0.52 and 5.052 respectively. The script fails on Verilator warnings and Yosys structural errors. The single-file NgVeri model exempts only the embedded core declaration from the filename check.
