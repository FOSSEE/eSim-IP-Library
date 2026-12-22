# apbreg49162 — APB register bank

Four 32-bit registers occupy addresses 0x00, 0x04, 0x08 and 0x0C. When `PSEL` and `PENABLE` are high, the bank returns read data or updates the byte lanes enabled by `PSTRB`. Addresses with nonzero upper four bits assert `PSLVERR`.

## Block diagram

![APB register bank showing input and output ports](block_diagram.svg)

The suffix counts **49 input bits** and **162 output bits** on the eSim interface, including clocks and control signals. Each bus contributes its full width.

- **Inputs** `PCLK`, `PRESETn`, `PADDR[7:0]`, `PSEL`, `PENABLE`, `PWRITE`, `PWDATA[31:0]`, `PSTRB[3:0]`
- **Outputs** `PRDATA[31:0]`, `PREADY`, `PSLVERR`, `reg0[31:0]`, `reg1[31:0]`, `reg2[31:0]`, `reg3[31:0]`

## Test circuit

Open the [eSim project](eSim_Project_Files/apbreg49162/apbreg49162.proj) in its [project directory](eSim_Project_Files/apbreg49162/). The [KiCad schematic](eSim_Project_Files/apbreg49162/apbreg49162.kicad_sch) maps the simulation nets from the stimulus bank through the ADC bridge, Verilog model and DAC bridge to the probes. The symbols group the source and measurement channels. The [Ngspice deck](eSim_Project_Files/apbreg49162/apbreg49162.cir.out) defines the actual waveforms and bridge parameters. Use this deck directly for simulation. Regenerating a netlist from the schematic alone will omit the stimulus definitions.

1. In eSim 2.6 with FOSSEE’s NgVeri-enabled Ngspice 45, build and install [`apbreg49162.v`](Verilog_Files/apbreg49162.v) as model `apbreg49162`.
2. Run the supplied `.cir.out` in eSim for case 1, or run the three decks from this IP folder using the NgVeri-enabled Ngspice executable.

```bash
cd eSim_Project_Files/apbreg49162
for deck in apbreg49162.cir case2.cir case3.cir; do
    ngspice -b "$deck" -o "$deck.log" || exit 1
done
```

## Recorded simulation results

Each row links to the test deck, eSim captures and a JSON record of the expected and observed values. [Evidence](Evidence/) also contains saved input and output plot tables. The captures and JSON records retain the original model name `apb_register_bank`. The submitted module and decks use `apbreg49162` with the same signal definitions and stimuli.

| Case | Stimulus | Waveforms | Result |
| --- | --- | --- | --- |
| [1](eSim_Project_Files/apbreg49162/apbreg49162.cir) | APB full-word write 0x12345678 at address 0x00, then read | [Input](Evidence/case1/input_signal.png) · [Output](Evidence/case1/output_response.png) | [PASS](Evidence/case1/result.json) |
| [2](eSim_Project_Files/apbreg49162/case2.cir) | APB full-word write 0xA5C35A69 at address 0x04, then read | [Input](Evidence/case2/input_signal.png) · [Output](Evidence/case2/output_response.png) | [PASS](Evidence/case2/result.json) |
| [3](eSim_Project_Files/apbreg49162/case3.cir) | APB full-word write 0xDEADBEEF at address 0x0C, then read | [Input](Evidence/case3/input_signal.png) · [Output](Evidence/case3/output_response.png) | [PASS](Evidence/case3/result.json) |

## RTL verification

The test checks reset, write strobes, readback, readiness and invalid-address handling.

Run `bash Verilog_Files/run_tests.sh` from this directory. The script uses [RTL](Verilog_Files/apbreg49162.v) and [testbenches](Verilog_Files/tb/) with Icarus Verilog, Yosys and Verilator. The tested versions were 12.0, 0.52 and 5.052 respectively. The script fails on Verilator warnings and Yosys structural errors.
