# canctrl3240 — CAN 2.0 frame engine

The CAN frame engine handles bit stuffing, CRC-15, acknowledgement and frame checks. The RTL supports 11-bit and 29-bit identifiers. The eSim test connects two instances with a wired-AND bus and uses an 11-bit identifier and two payload bytes. The receive register presents the bytes in wire order, so transmitting `0x5AA5` gives `0xA55A` at the receiver. The design requires an external bit tick and transceiver. It omits error confinement, automatic retransmission and bus-off recovery.

## Block diagram

![CAN 2.0 frame engine showing input and output ports](block_diagram.svg)

The suffix counts **32 input bits** and **40 output bits** on the eSim interface, including clocks and control signals. Each bus contributes its full width.

- **Inputs** `clk`, `rst_n`, `bit_tick`, `tx_valid`, `tx_id[10:0]`, `tx_data[15:0]`, `can_rx`
- **Outputs** `tx_ready`, `can_tx`, `tx_done`, `tx_ack_error`, `tx_arbitration_lost`, `tx_error`, `rx_valid`, `rx_id[10:0]`, `rx_dlc[3:0]`, `rx_data[15:0]`, `rx_error`, `tx_busy`

## Test circuit

Open the [eSim project](eSim_Project_Files/canctrl3240/canctrl3240.proj) in its [project directory](eSim_Project_Files/canctrl3240/). The [KiCad schematic](eSim_Project_Files/canctrl3240/canctrl3240.kicad_sch) maps the simulation nets from the stimulus bank through the ADC bridge, Verilog model and DAC bridge to the probes. The symbols group the source and measurement channels. The [Ngspice deck](eSim_Project_Files/canctrl3240/canctrl3240.cir.out) defines the actual waveforms and bridge parameters. Use this deck directly for simulation. Regenerating a netlist from the schematic alone will omit the stimulus definitions.

1. In eSim 2.6 with FOSSEE’s NgVeri-enabled Ngspice 45, build and install [`canctrl3240.v`](Verilog_Files/canctrl3240.v) as model `canctrl3240`. This self-contained eSim model wraps the RTL for NgVeri. Compile the standalone RTL separately when testing the core.
2. Run the supplied `.cir.out` in eSim for case 1, or run the three decks from this IP folder using the NgVeri-enabled Ngspice executable.

```bash
cd eSim_Project_Files/canctrl3240
for deck in canctrl3240.cir case2.cir case3.cir; do
    ngspice -b "$deck" -o "$deck.log" || exit 1
done
```

## Recorded simulation results

Each row links to the test deck, eSim captures and a JSON record of the expected and observed values. [Evidence](Evidence/) also contains saved input and output plot tables. The captures and JSON records retain the original model name `can2_controller`. The submitted module and decks use `canctrl3240` with the same signal definitions and stimuli.

| Case | Stimulus | Waveforms | Result |
| --- | --- | --- | --- |
| [1](eSim_Project_Files/canctrl3240/canctrl3240.cir) | standard CAN data frame: ID=0x321, DLC=2, transmitted data=0x5AA5 | [Input](Evidence/case1/input_signal.png) · [Output](Evidence/case1/output_response.png) | [PASS](Evidence/case1/result.json) |
| [2](eSim_Project_Files/canctrl3240/case2.cir) | standard CAN data frame: ID=0x155, DLC=2, transmitted data=0x1234 | [Input](Evidence/case2/input_signal.png) · [Output](Evidence/case2/output_response.png) | [PASS](Evidence/case2/result.json) |
| [3](eSim_Project_Files/canctrl3240/case3.cir) | standard CAN data frame: ID=0x4AA, DLC=2, transmitted data=0xC33C | [Input](Evidence/case3/input_signal.png) · [Output](Evidence/case3/output_response.png) | [PASS](Evidence/case3/result.json) |

## RTL verification

Two simulated nodes exchange standard and extended frames. The test checks the identifier, length, payload, stuffing and acknowledgement.

Run `bash Verilog_Files/run_tests.sh` from this directory. The script uses [RTL](Verilog_Files/rtl/can2_controller.v) and [testbenches](Verilog_Files/tb/) with Icarus Verilog, Yosys and Verilator. The tested versions were 12.0, 0.52 and 5.052 respectively. The script fails on Verilator warnings and Yosys structural errors. The single-file NgVeri model exempts only the embedded core declaration from the filename check.
