# i2srx434 — Stereo I²S receiver

The receiver samples serial data on each rising edge of `bclk` and observes the I²S one-bit delay after a word-select transition. A complete 16-bit sample updates the left or right output and pulses its valid signal. The source supplies the bit clock and word select. Drive a word-select transition one clock before the first MSB. In 16-clock slots, the previous channel’s LSB arrives on the transition itself. In longer slots, the receiver ignores padding after bit 16.

## Block diagram

![Stereo I²S receiver showing input and output ports](block_diagram.svg)

The suffix counts **4 input bits** and **34 output bits** on the eSim interface, including clocks and control signals. Each bus contributes its full width.

- **Inputs** `bclk`, `rst_n`, `ws`, `sd`
- **Outputs** `left_sample[15:0]`, `right_sample[15:0]`, `left_valid`, `right_valid`

## Test circuit

Open the [eSim project](eSim_Project_Files/i2srx434/i2srx434.proj) in its [project directory](eSim_Project_Files/i2srx434/). The [KiCad schematic](eSim_Project_Files/i2srx434/i2srx434.kicad_sch) maps the simulation nets from the stimulus bank through the ADC bridge, Verilog model and DAC bridge to the probes. The symbols group the source and measurement channels. The [Ngspice deck](eSim_Project_Files/i2srx434/i2srx434.cir.out) defines the actual waveforms and bridge parameters. Use this deck directly for simulation. Regenerating a netlist from the schematic alone will omit the stimulus definitions.

1. In eSim 2.6 with FOSSEE’s NgVeri-enabled Ngspice 45, build and install [`i2srx434.v`](Verilog_Files/i2srx434.v) as model `i2srx434`. This self-contained eSim model wraps the RTL for NgVeri. Compile the standalone RTL separately when testing the core.
2. Run the supplied `.cir.out` in eSim for case 1, or run the three decks from this IP folder using the NgVeri-enabled Ngspice executable.

```bash
cd eSim_Project_Files/i2srx434
for deck in i2srx434.cir case2.cir case3.cir; do
    ngspice -b "$deck" -o "$deck.log" || exit 1
done
```

## Recorded simulation results

Each row links to the test deck, eSim captures and a JSON record of the expected and observed values. [Evidence](Evidence/) also contains saved input and output plot tables. The captures and JSON records retain the original model name `i2s_receiver`. The submitted module and decks use `i2srx434` with the same signal definitions and stimuli.

| Case | Stimulus | Waveforms | Result |
| --- | --- | --- | --- |
| [1](eSim_Project_Files/i2srx434/i2srx434.cir) | stereo I2S samples: left=0xA55A, right=0x3CC3 (MSB first) | [Input](Evidence/case1/input_signal.png) · [Output](Evidence/case1/output_response.png) | [PASS](Evidence/case1/result.json) |
| [2](eSim_Project_Files/i2srx434/case2.cir) | stereo I2S samples: left=0x1234, right=0xABCD (MSB first) | [Input](Evidence/case2/input_signal.png) · [Output](Evidence/case2/output_response.png) | [PASS](Evidence/case2/result.json) |
| [3](eSim_Project_Files/i2srx434/case3.cir) | stereo I2S samples: left=0x55AA, right=0x0FF0 (MSB first) | [Input](Evidence/case3/input_signal.png) · [Output](Evidence/case3/output_response.png) | [PASS](Evidence/case3/result.json) |

## RTL verification

The tests check both channels and their valid pulses. The slot regression exercises continuous stereo pairs at 16, 17, 24 and 32 clocks per channel on both the standalone RTL and the eSim model.

Run `bash Verilog_Files/run_tests.sh` from this directory. The script uses [RTL](Verilog_Files/rtl/i2s_receiver.v) and [testbenches](Verilog_Files/tb/) with Icarus Verilog, Yosys and Verilator. The tested versions were 12.0, 0.52 and 5.052 respectively. The script fails on Verilator warnings and Yosys structural errors. The single-file NgVeri model exempts only the embedded core declaration from the filename check.
