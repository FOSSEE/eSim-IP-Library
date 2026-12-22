# crc2919 — CRC-16/CCITT-FALSE

The stream engine processes one byte at a time, most significant bit first. A `start` pulse loads 0xFFFF. Each byte accepted while `busy` and `data_valid` are high updates the CRC using polynomial 0x1021, without reflection or a final XOR. A `check` pulse compares the result with `expected_crc` and asserts `done`.

## Block diagram

![CRC-16/CCITT-FALSE showing input and output ports](block_diagram.svg)

The suffix counts **29 input bits** and **19 output bits** on the eSim interface, including clocks and control signals. Each bus contributes its full width.

- **Inputs** `clk`, `rst_n`, `start`, `data_valid`, `data_in[7:0]`, `check`, `expected_crc[15:0]`
- **Outputs** `crc[15:0]`, `busy`, `done`, `match`

## Test circuit

Open the [eSim project](eSim_Project_Files/crc2919/crc2919.proj) in its [project directory](eSim_Project_Files/crc2919/). The [KiCad schematic](eSim_Project_Files/crc2919/crc2919.kicad_sch) maps the simulation nets from the stimulus bank through the ADC bridge, Verilog model and DAC bridge to the probes. The symbols group the source and measurement channels. The [Ngspice deck](eSim_Project_Files/crc2919/crc2919.cir.out) defines the actual waveforms and bridge parameters. Use this deck directly for simulation. Regenerating a netlist from the schematic alone will omit the stimulus definitions.

1. In eSim 2.6 with FOSSEE’s NgVeri-enabled Ngspice 45, build and install [`crc2919.v`](Verilog_Files/crc2919.v) as model `crc2919`.
2. Run the supplied `.cir.out` in eSim for case 1, or run the three decks from this IP folder using the NgVeri-enabled Ngspice executable.

```bash
cd eSim_Project_Files/crc2919
for deck in crc2919.cir case2.cir case3.cir; do
    ngspice -b "$deck" -o "$deck.log" || exit 1
done
```

## Recorded simulation results

Each row links to the test deck, eSim captures and a JSON record of the expected and observed values. [Evidence](Evidence/) also contains saved input and output plot tables. The captures and JSON records retain the original model name `crc16_ccitt`. The submitted module and decks use `crc2919` with the same signal definitions and stimuli.

| Case | Stimulus | Waveforms | Result |
| --- | --- | --- | --- |
| [1](eSim_Project_Files/crc2919/crc2919.cir) | ASCII '123456789' | [Input](Evidence/case1/input_signal.png) · [Output](Evidence/case1/output_response.png) | [PASS](Evidence/case1/result.json) |
| [2](eSim_Project_Files/crc2919/case2.cir) | ASCII 'HELLO1234' | [Input](Evidence/case2/input_signal.png) · [Output](Evidence/case2/output_response.png) | [PASS](Evidence/case2/result.json) |
| [3](eSim_Project_Files/crc2919/case3.cir) | ASCII 'OpenAI123' | [Input](Evidence/case3/input_signal.png) · [Output](Evidence/case3/output_response.png) | [PASS](Evidence/case3/result.json) |

## RTL verification

The test checks that the ASCII string `123456789` gives `0x29B1` and exercises both comparison outcomes.

Run `bash Verilog_Files/run_tests.sh` from this directory. The script uses [RTL](Verilog_Files/crc2919.v) and [testbenches](Verilog_Files/tb/) with Icarus Verilog, Yosys and Verilator. The tested versions were 12.0, 0.52 and 5.052 respectively. The script fails on Verilator warnings and Yosys structural errors.
