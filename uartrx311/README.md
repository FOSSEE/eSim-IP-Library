# uartrx311 — UART receiver

A two-flop synchronizer samples the serial input. The receiver checks the start bit at its midpoint, collects eight bits least significant bit first and checks one stop bit. It pulses `data_valid` for a valid byte or `framing_error` for a low stop bit. The default bit period is 16 clock cycles.

## Block diagram

![UART receiver showing input and output ports](block_diagram.svg)

The suffix counts **3 input bits** and **11 output bits** on the eSim interface, including clocks and control signals. Each bus contributes its full width.

- **Inputs** `clk`, `rst_n`, `rx`
- **Outputs** `data_out[7:0]`, `data_valid`, `framing_error`, `busy`

## Test circuit

Open the [eSim project](eSim_Project_Files/uartrx311/uartrx311.proj) in its [project directory](eSim_Project_Files/uartrx311/). The [KiCad schematic](eSim_Project_Files/uartrx311/uartrx311.kicad_sch) maps the simulation nets from the stimulus bank through the ADC bridge, Verilog model and DAC bridge to the probes. The symbols group the source and measurement channels. The [Ngspice deck](eSim_Project_Files/uartrx311/uartrx311.cir.out) defines the actual waveforms and bridge parameters. Use this deck directly for simulation. Regenerating a netlist from the schematic alone will omit the stimulus definitions.

1. In eSim 2.6 with FOSSEE’s NgVeri-enabled Ngspice 45, build and install [`uartrx311.v`](Verilog_Files/uartrx311.v) as model `uartrx311`.
2. Run the supplied `.cir.out` in eSim for case 1, or run the three decks from this IP folder using the NgVeri-enabled Ngspice executable.

```bash
cd eSim_Project_Files/uartrx311
for deck in uartrx311.cir case2.cir case3.cir; do
    ngspice -b "$deck" -o "$deck.log" || exit 1
done
```

## Recorded simulation results

Each row links to the test deck, eSim captures and a JSON record of the expected and observed values. [Evidence](Evidence/) also contains saved input and output plot tables. The captures and JSON records retain the original model name `uart_rx`. The submitted module and decks use `uartrx311` with the same bytes and baud rate. The RX stimulus uses strictly increasing timestamps. A transition that previously shared a timestamp with the preceding level now starts 1 ps before its target time.

| Case | Stimulus | Waveforms | Result |
| --- | --- | --- | --- |
| [1](eSim_Project_Files/uartrx311/uartrx311.cir) | 8-N-1 UART serial frame carrying 0xA6 (LSB first) | [Input](Evidence/case1/input_signal.png) · [Output](Evidence/case1/output_response.png) | [PASS](Evidence/case1/result.json) |
| [2](eSim_Project_Files/uartrx311/case2.cir) | 8-N-1 UART serial frame carrying 0x3C (LSB first) | [Input](Evidence/case2/input_signal.png) · [Output](Evidence/case2/output_response.png) | [PASS](Evidence/case2/result.json) |
| [3](eSim_Project_Files/uartrx311/case3.cir) | 8-N-1 UART serial frame carrying 0xD2 (LSB first) | [Input](Evidence/case3/input_signal.png) · [Output](Evidence/case3/output_response.png) | [PASS](Evidence/case3/result.json) |

## RTL verification

The test decodes `0xA6` and injects an invalid stop bit to check framing-error detection.

Run `bash Verilog_Files/run_tests.sh` from this directory. The script uses [RTL](Verilog_Files/uartrx311.v) and [testbenches](Verilog_Files/tb/) with Icarus Verilog, Yosys and Verilator. The tested versions were 12.0, 0.52 and 5.052 respectively. The script fails on Verilator warnings and Yosys structural errors.
