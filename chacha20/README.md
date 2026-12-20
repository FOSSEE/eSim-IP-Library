# chacha20 - ChaCha20 Block Function Core

## Description
ChaCha20 is a stream cipher used in secure internet connections. Its state is 16 words of 32 bits that hold constants, a key, a counter and a nonce. The core mixes this state for 20 rounds and then adds the starting state back to the result, giving a 16-word output block.

This IP is a ChaCha20 block function core written in Verilog for eSim. It follows RFC 8439. The core accepts a start pulse, runs the 20 rounds one per clock, and raises a done flag when the result is ready. The 16 output words are read through `rd_addr` (4 bits), which selects the 32-bit word shown on `rd_data`. A load port allows a key, nonce and counter to be written.

## How It Works
- **Quarter round (`chacha20_qr`):** purely combinational. It does the add, XOR and rotate steps of RFC 8439, section 2.1, with rotations of 16, 12, 8 and 7 bits.
- **Core (`chacha20_core`):** uses four quarter rounds in parallel. Even rounds work on the columns of the state and odd rounds on the diagonals, selected by the lowest bit of the round counter. So 20 rounds take 20 clock cycles.
- **FSM:** three states (idle, run, final). On `start` the initial state is loaded, 20 round cycles follow, and a final cycle adds the initial state back to give the 16-word output block.
- **Latency:** 1 load cycle + 20 round cycles + 1 final-add cycle.
- **NgVeri friendly:** no signal is wider than 32 bits, so the 512-bit state is held in sixteen 32-bit registers. This keeps the design readable by the eSim NgVeri flow.

## Load Port Map
The key, counter and nonce are written through the load port while the core is not busy.

| `wr_addr` | Written value |
|-----------|---------------|
| 0 to 7 | Key words |
| 8 | Block counter |
| 9 to 11 | Nonce words |

Usage: write key, counter and nonce, pulse `start`, wait for `done`, then read the 16 words through `rd_addr` and `rd_data`.

## Block Diagram
![Block diagram](block_diagram_chacha20.png.jpeg)

## Ports
| Direction | Port | Description |
|-----------|------|-------------|
| Input | `clk`, `rst` | Clock and reset |
| Input | `start` | Starts a block computation |
| Input | `wr_en`, `wr_addr[3:0]`, `wr_data[31:0]` | Load port for key, nonce and counter |
| Input | `rd_addr[3:0]` | Selects the output word to read |
| Output | `rd_data[31:0]` | Selected output word |
| Output | `busy` | High while the rounds are running |
| Output | `done` | High when the result is ready |

The `chacha20_core` symbol (U1) in eSim has 78 pins: 44 inputs (pins 1 to 44) and 34 outputs (pins 45 to 78). Buses are shown bit by bit, for example `wr_data31` to `wr_data0`.

## Folder Structure
```
chacha20/
├── README.md
├── block_diagram_chacha20.png.jpeg   block diagram
├── block_diagram_chacha20.pdf        block diagram (PDF)
├── esim_schematic_chacha20.png       eSim test circuit
├── simulation_chacha20.png           eSim simulation waveform
├── esim_project/                     eSim test circuit project files
└── verilog/                          Verilog design and testbench
```

## Verilog Files
| File | Purpose |
|------|---------|
| `chacha20_qr.v` | Quarter round (combinational) |
| `chacha20_core.v` | Block function core: 4 parallel quarter rounds, FSM, load and read ports |
| `tb_chacha20.v` | Self-checking testbench against RFC 8439 reference vectors |

## Testbench
`tb_chacha20.v` checks four cases against the reference vectors of RFC 8439:
1. Quarter round (section 2.1.1)
2. Full 16-word block function (section 2.3.2)
3. All-zero key, nonce and counter (Appendix A.1, test 1, word 0)
4. Reset in the middle of a run, followed by a re-run of test 2

A watchdog stops the run if `done` never rises.

## eSim Test Circuit
The default all-zero key, nonce and counter are used, and word 0 is read. A 50 kHz clock is used with `rst` held high for the first 0.1 ms, followed by a single clock-wide `start` pulse. ADC bridges drive the inputs and DAC bridges bring `rd_data`, `busy` and `done` back to the plots.

![eSim test circuit](esim_schematic_chacha20.png)

## Simulation Result
![Simulation waveform](simulation_chacha20.png)

| Signal | What it shows |
|--------|---------------|
| Clock / reset | 50 kHz clock; reset high for the first 0.1 ms |
| `start` | One clock-wide pulse at about 0.13 ms |
| `busy` | High for about 0.4 ms = 20 clocks (20 rounds) |
| `done` | Goes high at about 0.54 ms, result is ready |
| `rd_data` | Holds `0xADE0B876`, the reference first word |

The core computes a correct ChaCha20 block: word 0 matches the reference exactly.

**Next test:** read the other 15 words with `rd_addr` (word 1 should be `0x903DF1A0`), then load a real key through the load port.

## Author
Shaik Yasmin, RGUKT Nuzvid
eSim Digital IP Design Internship 2026, FOSSEE, IIT Bombay
Mentor: Ms. Shanthi Priya K
