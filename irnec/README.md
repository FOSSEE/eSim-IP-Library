# irnec - IR NEC Protocol Controller

## Description
NEC IR is an infrared remote-control protocol. A frame starts with a leading burst, followed by the address and command bits sent as timed pulses.

This IP is an IR NEC protocol controller written in Verilog for eSim. It has both a transmitter (`nec_ir_tx.v`) and a receiver (`nec_ir_rx.v`). The top module `nec_ir_top` combines them in loop-back: a `start` pulse makes the transmitter send a frame, and the receiver decodes it. The eSim project is named `IRNEC_Protocol_Controller`.

## How It Works
- **Frame format:** the transmitter sends the address, the inverted address, the command and the inverted command, LSB first.
- **Timing:** everything is built from a base unit T = 562.5 us.

| Symbol | Timing |
|--------|--------|
| Leading burst | 16T mark (9 ms), 8T space (4.5 ms) |
| Logic 0 | 1T mark, 1T space |
| Logic 1 | 1T mark, 3T space |
| Stop | 1T mark |
| Repeat code | 16T mark, 4T space, 1T stop mark |

- **Carrier:** the mark is modulated with a 38 kHz carrier. `ir_out` is the envelope AND the carrier.
- **Receiver:** measures every pulse width in clock cycles and checks it against a window around its nominal value. It also checks that the address and command match their complements before it raises `rx_valid`. A bad width, a timeout or a failed complement check raises `rx_error`.
- **Loop-back:** in `nec_ir_top` the transmitter's un-modulated envelope (`ir_env`) is connected to the receiver input, and both blocks are set to a unit of 8 clock cycles.

## Block Diagram
![Block diagram](block_diagram_irnec.png.jpeg)

## Ports
### Top module `nec_ir_top`
| Direction | Port | Description |
|-----------|------|-------------|
| Input | `clk`, `rst` | Clock and reset |
| Input | `start` | Starts sending a frame |
| Input | `repeat_req` | Requests a repeat frame |
| Input | `tx_addr[7:0]`, `tx_cmd[7:0]` | Address and command to send |
| Output | `ir_out` | Infrared output bursts (38 kHz modulated) |
| Output | `tx_busy`, `tx_done` | Transmission in progress / finished |
| Output | `rx_addr[7:0]`, `rx_cmd[7:0]` | Decoded address and command |
| Output | `rx_valid`, `rx_repeat` | Frame received / repeat frame received |
| Output | `rx_error` | Set when a frame is corrupted |

The `nec_ir_top` symbol has 42 pins: 20 inputs and 22 outputs.

### Transmitter `nec_ir_tx`
| Direction | Port | Description |
|-----------|------|-------------|
| Input | `clk`, `rst` | Clock and synchronous active-high reset |
| Input | `start` | 1-clock pulse: send an address/command frame |
| Input | `repeat_req` | 1-clock pulse: send a repeat code |
| Input | `addr[7:0]`, `cmd[7:0]` | Address and command |
| Output | `ir_env` | Un-modulated envelope (active high) |
| Output | `ir_out` | Envelope AND 38 kHz carrier |
| Output | `busy` | Transmission in progress |
| Output | `done` | 1-clock pulse at the end of a frame |

### Receiver `nec_ir_rx`
| Direction | Port | Description |
|-----------|------|-------------|
| Input | `clk`, `rst` | Clock and reset |
| Input | `ir_in` | Demodulated envelope (high during a mark) |
| Output | `addr[7:0]`, `cmd[7:0]` | Decoded address and command |
| Output | `data_valid` | 1-clock pulse when a valid frame is received |
| Output | `repeat_flag` | 1-clock pulse on a repeat code |
| Output | `error` | 1-clock pulse on a bad pulse width, timeout or failed complement check |

## Parameters
| Module | Parameter | Default | Meaning |
|--------|-----------|---------|---------|
| `nec_ir_tx` | `UNIT_CLKS` | 8 | Clock cycles in 562.5 us (`CLK_FREQ * 562.5e-6`) |
| `nec_ir_tx` | `CARRIER_HALF` | 2 | Clock cycles in half a 38 kHz period (`CLK_FREQ / 76000`) |
| `nec_ir_rx` | `UNIT_CLKS` | 8 | Clock cycles in one unit T |
| `nec_ir_rx` | `INVERT_INPUT` | 0 | Set to 1 for a TSOP-style receiver that idles high and goes low during a mark |

The defaults assume a 1 MHz clock.

## Design Details
- **Transmitter FSM:** six states: idle, leading mark, leading space, bit mark, bit space and stop mark.
- **Receiver FSM:** six states: idle, leading mark, leading space, bit mark, bit space and stop mark. The input goes through a synchroniser and an edge detector before the pulse widths are measured.
- **Receiver timing windows** (T = `UNIT_CLKS`, in clock cycles):

| Pulse | Window |
|-------|--------|
| Leading mark (about 16T) | 12T to 20T |
| Leading space (about 8T) | 6T to 10T |
| Repeat space (about 4T) | 3T to 5T |
| Bit mark and stop mark (about 1T) | 0.5T to 1.5T |
| Logic 0 space (about 1T) | 0.5T to 1.5T |
| Logic 1 space (about 3T) | 2.5T to 3.5T |
| Generic timeout | 24T |

## Folder Structure
```
irnec/
├── README.md
├── block_diagram_irnec.png.jpeg   block diagram
├── block_diagram_irnec.pdf        block diagram (PDF)
├── simulation_irnec.png           eSim simulation waveform
└── esim_project/                  eSim test circuit project files (IRNEC_Protocol_Controller) and Verilog files
```

## Verilog Files
| File | Purpose |
|------|---------|
| `nec_ir_tx.v` | NEC IR transmitter (frame and repeat code, 38 kHz carrier) |
| `nec_ir_rx.v` | NEC IR receiver (pulse-width windows, complement check) |
| `nec_ir_top.v` | Loop-back top module: transmitter to receiver (NgVeri version for eSim) |
| `nec_ir_tb.v` | Self-checking testbench |

## Testbench
`nec_ir_tb.v` runs at 1 MHz and sends, in this order:
1. Frame 00/45
2. Frame 1F/E2
3. Frame A5/5A
4. One repeat code
5. Frame FF/00

After each frame it checks that the received address and command match, and it checks that the repeat code is detected. Any `rx_error` pulse counts as a failure. The testbench prints `ALL TESTS PASSED` when there are no errors.

## eSim Test Circuit
Pulse sources drive the clock (`clk0`), reset (`rst0`) and start (`start0`) inputs through ADC bridges. The outputs return through DAC bridges to a plot. The `start` input is pulsed at 0 and 1.5 ms, so two frames are sent. The schematic is in the `esim_project` folder.

## Simulation Result
![Simulation waveform](simulation_irnec.png)

The start pulses at 0 and 1.5 ms produce two frames, with bursts on `ir_out` and pulses on `tx_busy`, `tx_done` and `rx_valid`. The receiver outputs `rx_cmd` = `0x45` and `rx_addr` = `0`, and `rx_error` stays 0.

The transmitter and receiver work together correctly for the tested frame.

**Next test:** change `tx_addr` and `tx_cmd`, try `repeat_req`, and corrupt a frame to see `rx_error`.

## contact
Shaik Yasmin, RGUKT Nuzvid
eSim Digital IP Design Internship 2026, FOSSEE, IIT Bombay
