# aesenc1312 — AES-128 encryptor

The AES-128 core processes a single block in ten rounds. Pulse `begin_block`, then supply 16 key bytes followed by 16 plaintext bytes, most significant byte first. The adapter accepts bytes when `in_valid` and `in_ready` are high. It returns 16 ciphertext bytes through the output handshake. The module handles encryption only.

## Block diagram

![AES-128 encryptor showing input and output ports](block_diagram.svg)

The suffix counts **13 input bits** and **12 output bits** on the eSim interface, including clocks and control signals. Each bus contributes its full width.

- **Inputs** `clk`, `rst_n`, `begin_block`, `in_valid`, `in_byte[7:0]`, `out_ready`
- **Outputs** `in_ready`, `out_valid`, `out_byte[7:0]`, `busy`, `done`

## Test circuit

Open the [eSim project](eSim_Project_Files/aesenc1312/aesenc1312.proj) in its [project directory](eSim_Project_Files/aesenc1312/). The [KiCad schematic](eSim_Project_Files/aesenc1312/aesenc1312.kicad_sch) maps the simulation nets from the stimulus bank through the ADC bridge, Verilog model and DAC bridge to the probes. The symbols group the source and measurement channels. The [Ngspice deck](eSim_Project_Files/aesenc1312/aesenc1312.cir.out) defines the actual waveforms and bridge parameters. Use this deck directly for simulation. Regenerating a netlist from the schematic alone will omit the stimulus definitions.

1. In eSim 2.6 with FOSSEE’s NgVeri-enabled Ngspice 45, build and install [`aesenc1312.v`](Verilog_Files/aesenc1312.v) as model `aesenc1312`.
2. Run the supplied `.cir.out` in eSim for case 1, or run the three decks from this IP folder using the NgVeri-enabled Ngspice executable.

```bash
cd eSim_Project_Files/aesenc1312
for deck in aesenc1312.cir case2.cir case3.cir; do
    ngspice -b "$deck" -o "$deck.log" || exit 1
done
```

## Recorded simulation results

Each row links to the test deck, eSim captures and a JSON record of the expected and observed values. [Evidence](Evidence/) also contains saved input and output plot tables. The captures and JSON records retain the original model name `aes128`. The submitted module and decks use `aesenc1312` with the same signal definitions and stimuli.

| Case | Stimulus | Waveforms | Result |
| --- | --- | --- | --- |
| [1](eSim_Project_Files/aesenc1312/aesenc1312.cir) | FIPS-197: key=000102030405060708090A0B0C0D0E0F, plaintext=00112233445566778899AABBCCDDEEFF | [Input](Evidence/case1/input_signal.png) · [Output](Evidence/case1/output_response.png) | [PASS](Evidence/case1/result.json) |
| [2](eSim_Project_Files/aesenc1312/case2.cir) | zero key and plaintext: key=00000000000000000000000000000000, plaintext=00000000000000000000000000000000 | [Input](Evidence/case2/input_signal.png) · [Output](Evidence/case2/output_response.png) | [PASS](Evidence/case2/result.json) |
| [3](eSim_Project_Files/aesenc1312/case3.cir) | NIST SP 800-38A: key=2B7E151628AED2A6ABF7158809CF4F3C, plaintext=6BC1BEE22E409F96E93D7E117393172A | [Input](Evidence/case3/input_signal.png) · [Output](Evidence/case3/output_response.png) | [PASS](Evidence/case3/result.json) |

## RTL verification

One test checks published and all-zero block vectors. A second test verifies byte loading and output handshakes.

Run `bash Verilog_Files/run_tests.sh` from this directory. The script uses [RTL](Verilog_Files/aesenc1312.v) and [testbenches](Verilog_Files/tb/) with Icarus Verilog, Yosys and Verilator. The tested versions were 12.0, 0.52 and 5.052 respectively. The script fails on Verilator warnings and Yosys structural errors. The single-file NgVeri model exempts only the embedded core declaration from the filename check.
