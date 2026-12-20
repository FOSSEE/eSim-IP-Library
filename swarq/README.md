# swarq - Stop-and-Wait ARQ

## Description
ARQ stands for Automatic Repeat reQuest. In Stop-and-Wait ARQ the sender sends one frame and then waits for an acknowledgement (ACK). If the ACK arrives, the sender moves on to the next frame. If a timer expires first, the sender assumes the frame was lost and resends the same frame.

This IP is a complete Stop-and-Wait ARQ link written in Verilog for eSim. The top module `arq_top` contains a sender, a receiver, a channel that can lose frames, and a timer. The channel loss is controlled by `loss_rate` (4 bits) and can also be forced in either direction with `force_drop_fwd` and `force_drop_rev`. The design uses fixed widths (no parameters on the top module) so the eSim NgVeri parser can read the port list.

## How It Works
- **Sender:** sends one frame and waits for an ACK with the matching sequence bit. The ACK wins over a timeout in the same cycle, and ACKs with the wrong sequence bit are ignored.
- **Receiver:** sends an ACK for every frame, including duplicates, but delivers only the in-order frame.
- **Channel:** has one clock of latency in each direction. It drops frames or ACKs either by force (`force_drop_fwd`, `force_drop_rev`) or pseudo-randomly with an LFSR, controlled by `loss_rate` (0 to 15 out of 16).
- **Timer:** raises a one-cycle timeout after 10 clocks. The sender then resends the frame and `retx_count` goes up.

## Block Diagram
![Block diagram](block_diagram_arq.png.jpeg)

## Ports
| Direction | Port | Description |
|-----------|------|-------------|
| Input | `clk`, `rst_n` | Clock and active-low reset |
| Input | `send_req` | Request to send a frame |
| Input | `data_in[7:0]` | Data to send |
| Input | `loss_rate[3:0]` | Random channel loss, 0 to 15 out of 16 |
| Input | `force_drop_fwd`, `force_drop_rev` | Force a lost frame / lost ACK (directed tests) |
| Output | `busy`, `done` | Transfer in progress / transfer finished |
| Output | `data_out[7:0]`, `data_valid` | Received data and its valid flag |
| Output | `retx_count[15:0]` | Number of retransmissions |
| Output | `tx_frame_valid`, `rx_ack_valid` | Frame sent / ACK sent by the receiver (probe points for directed testbench drops) |

The `arq_top` symbol in eSim has 46 pins: 17 inputs and 29 outputs. Buses are shown bit by bit, for example `data_in7` to `data_in0`.

## Folder Structure
```
swarq/
├── README.md
├── block_diagram_arq.png.jpeg   block diagram
├── block_diagram_arq.pdf        block diagram (PDF)
├── esim_schematic_arq.png       eSim test circuit
├── simulation_arq.png           eSim simulation waveform
├── esim_project/                eSim test circuit project files
└── verilog/                     Verilog design and testbench
```

## Verilog Files
| File | Purpose |
|------|---------|
| `arq_top.v` | Top module: sender, channel, receiver and timer |
| `sender.v` | Sends one frame, waits for the matching ACK, resends on timeout |
| `receiver.v` | Delivers in-order frames and ACKs every frame |
| `channel.v` | Lossy channel with one clock of latency each way |
| `timer.v` | Retransmission timer |
| `tb_arq.v` | Self-checking testbench |

## Testbench
`tb_arq.v` checks four cases:
1. Clean channel with four words
2. One lost data frame
3. One lost ACK (the receiver must not deliver the duplicate)
4. 20 words with random loss of 6/16 in both directions

A scoreboard compares every delivered word with the word that was sent, and a watchdog stops the run if it hangs.

## eSim Test Circuit
Pulse sources drive `clk` (v1), `rst_n` (v2) and `send_req` (v3) through ADC bridges. Sources v4 and v5 drive the ONE and ZERO nets. The `data_in[7:0]` inputs are wired to these nets to set `data_in = 0xA5`. The inputs `loss_rate`, `force_drop_fwd` and `force_drop_rev` are tied to the ZERO net, which is the no-loss case. The clock is a 0 to 5 V pulse with a 10 us period. The transient analysis runs from 0 to 1 ms with a 1 us step, and `send_req` is pulsed four times in the run. The outputs return through DAC bridges to the plots.

![eSim test circuit](esim_schematic_arq.png)

## Simulation Result
![Simulation waveform](simulation_arq.png)

| Signal | What it shows |
|--------|---------------|
| `send_req` | Pulses four times in the 1 ms run: four frames sent |
| `busy` / `done` | `busy` is high during each transfer; `done` pulses when it ends |
| `tx_frame_valid` / `rx_ack_valid` | The frame goes out, then the ACK returns, in every transfer |
| `data_out` | Holds `0xA5` after the first frame, matching `data_in` |
| `retx_count` | All 16 lines stay 0: no loss, so no retransmission |

The no-loss case works: four frames were sent, four ACKs were received, `0xA5` was delivered each time, and there were zero retransmissions.

**Next test:** set `loss_rate` above 0 or use `force_drop_fwd` / `force_drop_rev`. The timer should expire, the sender should resend, and `retx_count` should rise.

## contact
Shaik Yasmin, RGUKT Nuzvid
eSim Digital IP Design Internship 2026, FOSSEE, IIT Bombay
