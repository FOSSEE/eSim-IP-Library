# fft3635 — 8-point complex FFT

The FFT accepts eight signed 16-bit complex samples. Three radix-2 stages use Q1.15 twiddle factors and halve the result at each stage. The output is the discrete Fourier transform divided by eight, in natural bin order. Deasserting `out_ready` holds the current bin until the next transfer.

## Block diagram

![8-point complex FFT showing input and output ports](block_diagram.svg)

The suffix counts **36 input bits** and **35 output bits** on the eSim interface, including clocks and control signals. Each bus contributes its full width.

- **Inputs** `clk`, `rst_n`, `in_valid`, `in_real[15:0]`, `in_imag[15:0]`, `out_ready`
- **Outputs** `in_ready`, `out_valid`, `out_real[15:0]`, `out_imag[15:0]`, `out_last`

## Test circuit

Open the [eSim project](eSim_Project_Files/fft3635/fft3635.proj) in its [project directory](eSim_Project_Files/fft3635/). The [KiCad schematic](eSim_Project_Files/fft3635/fft3635.kicad_sch) maps the simulation nets from the stimulus bank through the ADC bridge, Verilog model and DAC bridge to the probes. The symbols group the source and measurement channels. The [Ngspice deck](eSim_Project_Files/fft3635/fft3635.cir.out) defines the actual waveforms and bridge parameters. Use this deck directly for simulation. Regenerating a netlist from the schematic alone will omit the stimulus definitions.

1. In eSim 2.6 with FOSSEE’s NgVeri-enabled Ngspice 45, build and install [`fft3635.v`](Verilog_Files/fft3635.v) as model `fft3635`. This self-contained eSim model wraps the RTL for NgVeri. Compile the standalone RTL separately when testing the core.
2. Run the supplied `.cir.out` in eSim for case 1, or run the three decks from this IP folder using the NgVeri-enabled Ngspice executable.

```bash
cd eSim_Project_Files/fft3635
for deck in fft3635.cir case2.cir case3.cir; do
    ngspice -b "$deck" -o "$deck.log" || exit 1
done
```

## Recorded simulation results

Each row links to the test deck, eSim captures and a JSON record of the expected and observed values. [Evidence](Evidence/) also contains saved input and output plot tables. The captures and JSON records retain the original model name `fft_core`. The submitted module and decks use `fft3635` with the same signal definitions and stimuli.

| Case | Stimulus | Waveforms | Result |
| --- | --- | --- | --- |
| [1](eSim_Project_Files/fft3635/fft3635.cir) | 8-point impulse: x[0]=8000+j0, x[1..7]=0 | [Input](Evidence/case1/input_signal.png) · [Output](Evidence/case1/output_response.png) | [PASS](Evidence/case1/result.json) |
| [2](eSim_Project_Files/fft3635/case2.cir) | 8-point complex DC frame: x[0..7]=250+j50 | [Input](Evidence/case2/input_signal.png) · [Output](Evidence/case2/output_response.png) | [PASS](Evidence/case2/result.json) |
| [3](eSim_Project_Files/fft3635/case3.cir) | 8-point real bin-1 tone: [0, 707, 1000, 707, 0, -707, -1000, -707] | [Input](Evidence/case3/input_signal.png) · [Output](Evidence/case3/output_response.png) | [PASS](Evidence/case3/result.json) |

## RTL verification

The tests check an impulse, a DC frame and a complex tone, including bin order, final-bin signalling and output stalls.

Run `bash Verilog_Files/run_tests.sh` from this directory. The script uses [RTL](Verilog_Files/rtl/fft_core.v) and [testbenches](Verilog_Files/tb/) with Icarus Verilog, Yosys and Verilator. The tested versions were 12.0, 0.52 and 5.052 respectively. The script fails on Verilator warnings and Yosys structural errors. The single-file NgVeri model exempts only the embedded core declaration from the filename check.

Yosys reports that it maps the two eight-entry sample arrays to registers. The FFT needs to read and update both members of a pair on each calculation cycle. These mapping warnings are expected.
