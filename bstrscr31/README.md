# 4-Bit LFSR Bit Stream Scrambler (`bstrscr31`)

## Description

`bstrscr31` is a synchronous 4-bit self-synchronizing/feedback bit stream scrambler with **3 input bits** (`clk`, `rst`, `data_in`) and **1 output bit** (`data_out`). It XORs the incoming serial data bit with taps `shift_reg[3]` and `shift_reg[0]` to produce the scrambled output bit and shifts that feedback bit into the internal 4-bit shift register:

```verilog
feedback  = data_in ^ shift_reg[3] ^ shift_reg[0];
data_out  <= feedback;
shift_reg <= {shift_reg[2:0], feedback};
```

On an asynchronous active-high reset (`rst`), `shift_reg` initializes to `4'b1010` and `data_out` resets to `1'b0`.

## Block Diagram

![Block Diagram](./block_diagram.png)

## Pin Description

| Signal | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | Rising-edge clock |
| `rst` | Input | 1 | Asynchronous active-high reset |
| `data_in` | Input | 1 | Serial input bit stream |
| `data_out` | Output | 1 | Scrambled serial output bit stream |

## Folder Structure

- `eSim Test Circuit Project Files/` — KiCad/eSim schematic, netlist (`.cir`, `.cir.out`), analysis settings, and simulation plot data (`plot_data_v.txt`, `plot_data_i.txt`) for `bitstream_scramblermain`
- `Verilog Files/` — Verilog RTL (`scrambler.v`) and testbench (`scrambler_tb.v`)
- `Waveforms/` — eSim simulation waveform capture
- `block_diagram.png` — Block diagram of the IP

## Simulation Waveform

![eSim Waveform](./Waveforms/scrambler_ip.png)

> **Note:** The RTL (`scrambler.v`) matches the eSim simulation and resets `shift_reg` to `4'b1010`. The included standalone testbench (`scrambler_tb.v`) initializes its reference `expected_shift` to `4'b0000`.
