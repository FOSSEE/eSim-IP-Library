# dpcm1123 — DPCM Encoder and Decoder

## Description

A synthesizable Verilog first-order Differential Pulse Code Modulation (DPCM) codec (`dpcm_encoder`, `dpcm_decoder`, and loopback top module `dpcm_codec_top`) configured for FOSSEE eSim 2.6 mixed-signal simulation. It compresses 8-bit unsigned PCM samples into 4-bit signed two's-complement differential codes (`-8` to `+7`) using a uniform quantization step of `16` (`>>> 4` / `<<< 4`) and reconstructs 8-bit unsigned outputs with local and remote predictor lockstep synchronization.

## Features

- `dpcm_encoder`: Computes 10-bit signed prediction error `sample_in - predictor`, applies uniform quantization (`error >>> 4`), saturates `code_out[3:0]` to `[-8, +7]`, and updates the predictor with locally reconstructed saturated values (`[0, 255]`).
- `dpcm_decoder`: Sign-extends 4-bit two's-complement `code_in[3:0]`, scales by `16` (`<<< 4`), adds to its synchronized `predictor`, and clamps `recon_out[7:0]` to `[0, 255]`.
- Both encoder and decoder support synchronous active-high reset (`INITIAL_PREDICTOR = 8'd128`), gating predictor/output updates strictly on valid strobes (`sample_valid`, `code_valid`) and holding prior outputs during idle cycles.
- Processing latency: `1` clock cycle in `dpcm_encoder` (`sample_valid` -> `code_out` / `enc_recon_out`), `1` clock cycle in standalone `dpcm_decoder` (`code_valid` -> `recon_out`), and `2` clock cycles total decoder latency from encoder input (`sample_valid` -> `dec_recon_out`) in `dpcm_codec_top` loopback.

## Architecture

```mermaid
flowchart LR
    IN["clk, rst, sample_valid, sample_in[7:0]"] --> ENC["dpcm_encoder (U1)"]
    ENC -->|"code_out[3:0] (-8..+7), code_valid (1 clk latency)"| DEC["dpcm_decoder (U2)"]
    ENC -->|"enc_recon_out[7:0], enc_recon_vld (1 clk)"| TXOUT["Encoder Local Reconstruction (tx7..tx0)"]
    DEC -->|"dec_recon_out[7:0], dec_recon_vld (2 clk total)"| RXOUT["Decoder Reconstruction (rx7..rx0)"]
```


## Interface Bit Count (11 Input, 23 Output)

The numeric suffix (`dpcm1123`) counts **11 input bits** and **23 output bits** on `dpcm_codec_top` (`dpcm_encoder` + `dpcm_decoder` in eSim schematic):

- **Inputs (11 bits):** `clk`, `rst`, `sample_valid`, `sample_in[7:0]`
- **Outputs (23 bits):** `code_out[3:0]`, `code_valid`, `enc_recon_out[7:0]`, `enc_recon_vld`, `dec_recon_out[7:0]`, `dec_recon_vld`

## Project Contents

- `Verilog_Files/`: Synthesizable Verilog RTL modules (`Verilog_Files/dpcm_codec_top.v`, `Verilog_Files/rtl/dpcm_encoder.v`, `Verilog_Files/rtl/dpcm_decoder.v`).
- `Verilog_Files/tb/`: Verification testbench harness (`Verilog_Files/tb/dpcm_encoder_tb.v`, `Verilog_Files/tb/dpcm_decoder_tb.v`, `Verilog_Files/tb/dpcm_codec_top_tb.v`).
- `eSim_Project_Files/DPCM/`: eSim 2.6 project, KiCad schematic, netlists, and simulation settings (`DPCM.proj`, `DPCM.kicad_sch`, `DPCM.cir`, `DPCM.cir.out`, `DPCM.net`, `analysis`). Original module and schematic filenames are preserved unmodified so the `.cir.out` netlists and schematics open consistently.
- `waveforms/`: Original schematic capture and Ngspice simulation waveform PNGs (`Clock, Reset & Valid.png`, `schematic.png`, `Transmitter (Tx) vs Receiver (Rx) 2.png`, `Transmitter (Tx) vs Receiver (Rx).png`).

## Verification

- **Icarus Verilog unit and system logs (verified in original workspace):**
  - `dpcm_encoder_tb.v` (`dpcm_encoder_sim.log`): `136 / 136` checks passed (`0` failures) across constant, step, ramp, saturation (`-8`/`+7`, `0`/`255`), idle gaps, back-to-back streaming, and mid-operation reset.
  - `dpcm_decoder_tb.v` (`dpcm_decoder_sim.log`): `81 / 81` checks passed (`0` failures) across differential steps, upper/lower saturation at `255`/`0`, idle-hold behavior, and reset recovery.
  - `dpcm_codec_top_tb.v` (`dpcm_codec_top_sim.log`): `156 / 156` driven input samples verified in lockstep (`0` encoder/decoder/loopback mismatches) plus `357 / 357` hold checks passed (`0` failures).
- **Mixed-signal eSim/Ngspice simulation (`700 us` transient at `100 kHz` clock):** Captured in `waveforms/`, confirming `rst0` initialization (`128` mid-scale MSB high), `sample_valid0` enable, and `rx[7:0]` tracking `tx[7:0]` with the expected `1`-clock (`10 us`) decoder offset relative to encoder local reconstruction.

## Limitations

- Although `QUANT_STEP = 16` is declared as a module parameter, the quantization and inverse-scaling datapaths use fixed `>>> 4` and `<<< 4` arithmetic shifts, so changing `QUANT_STEP` without updating the shift widths does not alter hardware behavior.
- First-order predictor without entropy coding or bit-error protection; a corrupted `code_out` bit on the channel leaves the decoder predictor offset from the encoder predictor until synchronous `rst`.
- In `eSim_Project_Files/DPCM/DPCM.kicad_sch`, only `sample_in[7:6]` are driven by active voltage sources (`sample_in[5:0]` are tied to `0`).
