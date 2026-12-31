# LDPC Codec (`ldpc_codec_esim`) — README

> Modeled on the structure and tone of the `pcie_ep_lite` README. The IP name is `ldpc_codec_esim`; `ldpc_codec_esim` is the internal IP top, and the eSim flow wraps it through NgVeri so it can be instantiated in a mixed-signal test schematic.

---

## 1. IP Description and Purpose

`ldpc_codec_esim` is a synthesizable LDPC (Low-Density Parity-Check) codec subsystem, implemented in Verilog-2001. It integrates an SRAA (Shift-Register Accumulator Architecture) LDPC encoder and a simple LDPC decoder behind a single, simulation-friendly top-level port list.

The IP is intended as a reusable, eSim / NgVeri-compatible model of an LDPC forward-error-correction datapath: the same core serves systematic encoding of a 16-bit message into a 32-bit codeword and iterative decoding back to the 16-bit message, with single-bit error correction.

**Hierarchy.** The IP is organized in two layers:
- `ldpc_codec_esim` — the **internal IP top**. It instantiates and connects the sub-modules (`ldpc_sraa_encoder`, `ldpc_decoder_simple`) and defines the data and control interfaces.
- The leaf modules — SRAA encoder and simple decoder.

**Purpose:** a reusable LDPC codec model for the eSim / NgVeri mixed-signal flow. The core accepts a 16-bit message word, encodes it through the SRAA encoder into a 32-bit systematic codeword, and decodes a (possibly corrupted) 32-bit codeword back to the 16-bit message through the simple decoder. Status is reported through `data_out_valid` and `done`.

**Design intent:**
- Unified top-level (`ldpc_codec_esim`) exposing the codec to the eSim test schematic through a small, bridge-friendly port list.
- 16-bit message → 32-bit codeword systematic LDPC encoding (SRAA architecture).
- 32-bit codeword → 16-bit message decoding with single-bit error correction.
- Single clock domain (`clk0`), active-low reset (`rst0`).
- Pure Verilog-2001 for NgVeri conversion.

---

## 2. Functional Specifications

| Parameter | Value |
|---|---|
| IP name | `ldpc_codec_esim` |
| Internal IP top | `ldpc_codec_esim` |
| Encoder module | `ldpc_sraa_encoder` |
| Decoder module | `ldpc_decoder_simple` |
| Message width | 16 bits |
| Codeword width | 32 bits (systematic: 16 message + 16 parity) |
| Code rate | 1/2 |
| Clock | Single clock domain (`clk0`) |
| Reset | Active-low (`rst0`) |
| Status outputs | `data_out_valid`, `done` |
| Data inputs | `data_in[15:0]`, `data_in_valid` |
| Data outputs | `data_out[7:0]` (byte-serial), `data_out_valid`, `done` |
| Testbench | `ldpc_codec_esim_tb.v` (top `tb_ldpc_codec`) |

**Value representation:**

```
Message:   16-bit word (e.g. 0x5A3C)
Codeword:  32-bit systematic LDPC codeword
Encode:    message -> codeword
Decode:    codeword (clean or 1-bit error) -> message
```

**Mode map (configuration):**

| Config | Operation | Notes |
|---|---|---|
| `data_in_valid` | Start encode/decode | Qualifies `data_in` |
| `data_out_valid` | Output byte valid | Byte-serial output |
| `done` | Operation complete | Pulses after last byte |

**Special values:**

The testbench exercises the message `0x5A3C` and verifies that the decoder recovers `0x5A3C` from both a clean codeword and a codeword with a single-bit error injected. All 128 single-bit error positions are covered.

---

## 3. Input/Output Descriptions

### 3.1 `ldpc_codec_esim` top ports

| Signal | Dir | Width | Description |
|---|---|---|---|
| `clk0` | in | 1 | System clock |
| `rst0` | in | 1 | Active-low reset |
| `data_in` | in | 16 | Message / codeword input |
| `data_in_valid` | in | 1 | Input data valid |
| `data_out` | out | 8 | Output data (byte-serial) |
| `data_out_valid` | out | 1 | Output data valid |
| `done` | out | 1 | Operation complete |

### 3.2 Internal modules

`ldpc_codec_esim` is the internal IP top instantiated in the eSim test schematic. It exposes the data (`data_in` / `data_out`) and control (`data_in_valid` / `data_out_valid` / `done`) interfaces, and wires them to the two leaf modules.

**Protocol notes:**
- `rst0` is active-low and must be released before any transaction.
- `data_in_valid` qualifies `data_in`; the codec samples `data_in` on the rising clock edge while `data_in_valid` is asserted.
- `data_out_valid` pulses once per output byte; `done` pulses after the final byte.
- `data_out` is byte-serial; the full 16-bit message is emitted over two valid bytes.

---

## 4. Block Diagram

```mermaid
flowchart LR
    subgraph TOP["ldpc_codec_esim (internal IP top)"]
        direction LR
        ENC["ldpc_sraa_encoder<br/>SRAA LDPC encoder"]
        DEC["ldpc_decoder_simple<br/>simple LDPC decoder"]
    end

    DIN["data_in[15:0]<br/>data_in_valid"] --> ENC
    ENC --> DEC
    DEC --> DOUT["data_out[7:0]<br/>data_out_valid / done"]
    CLK["clk0 / rst0"] --> TOP
```

**Module summary:**

| Module | Function | Style |
|---|---|---|
| `ldpc_codec_esim` | Internal IP top: instantiates and connects the encoder and decoder; defines the data and control interfaces | structural |
| `ldpc_sraa_encoder` | SRAA LDPC encoder: 16-bit message → 32-bit systematic codeword | sequential |
| `ldpc_decoder_simple` | Simple LDPC decoder: 32-bit codeword → 16-bit message, single-bit error correction | sequential |
| `ldpc_codec_esim_tb.v` | Explicit testbench: encode, clean decode, corrected decode, all 1-bit errors | testbench |

**Latency / throughput summary:**

| Operation | Notes |
|---|---|
| Encode | 16-bit message → 32-bit codeword |
| Decode (clean) | 32-bit codeword → 16-bit message |
| Decode (1-bit error) | Corrects and returns the original message |
| 1-bit error sweep | All 128 single-bit positions verified |

---

## 5. Working Principle

**5.1 Hierarchy.** `ldpc_codec_esim` is the module converted through NgVeri and instantiated in the eSim test schematic. It contains `ldpc_sraa_encoder` and `ldpc_decoder_simple` and the interconnect between them. Nothing in the top depends on the testbench; the testbench only drives and checks the public port list.

**5.2 Encoding.** The `ldpc_sraa_encoder` implements a systematic LDPC encoder using the SRAA (Shift-Register Accumulator Architecture). A 16-bit message is encoded into a 32-bit codeword: the 16 message bits are preserved in systematic positions and 16 parity bits are computed by the shift-register accumulator. The code rate is 1/2.

**5.3 Decoding.** The `ldpc_decoder_simple` accepts a 32-bit codeword and recovers the 16-bit message. It corrects single-bit errors: the testbench injects an error at each of the 128 possible bit positions in turn and confirms the decoder returns the original `0x5A3C` in every case.

**5.4 Output framing.** `data_out` is byte-serial. `data_out_valid` pulses for each valid output byte, and `done` pulses after the final byte to mark operation completion.

**5.5 Reset behavior.** `rst0` is active-low. All implemented registers are initialized in the `if (!rst0)` branch — no `initial` blocks, which do not survive NgVeri conversion. Reset returns the codec to idle.

**5.6 Timescale note.** The compile log warns that `ldpc_sraa_encoder`, `ldpc_decoder_simple`, and `ldpc_codec_esim` inherit their timescale from the testbench, and that `ldpc_codec_esim` has no explicit time unit/precision. These are benign but should be fixed by adding `` `timescale 1ns/1ps `` to each source file.

---

## 6. Simulation/Test Results

The self-checking testbench `ldpc_codec_esim_tb.v` (top `tb_ldpc_codec`) exercises the codec through its public interface. The simulation log is the primary verification evidence.

**How to run:**

```
sim ldpc_codec_esim
```

**Test coverage (4 tests):**

| Test | Check | Result |
|---|---|---|
| T1 | Encode `5a 3c 11 ff` | ✅ PASS |
| T2 | Decode clean → `5a 3c` | ✅ PASS |
| T3 | Decode corrected → `5a 3c` | ✅ PASS |
| T4 | All 1-bit errors corrected (128 cases) | ✅ PASS |

**Observed console output (from the log):**

```
T1 ok  : encode 5a 3c 11 ff
T2 ok  : decode clean -> 5a 3c
T3 ok  : decode corrected -> 5a 3c
T4 ok  : all 1-bit errors corrected (128 cases)
*** PASS ***
ldpc_codec_esim_tb.v:118: $finish called at 17020000 (1ps)
```

**Notes on the testbench:**
- T1 validates the SRAA encoder output for the message `0x5A3C`.
- T2 validates clean decoding back to `0x5A3C`.
- T3 validates decoding of a codeword with an injected single-bit error.
- T4 sweeps all 128 single-bit error positions and confirms correction in every case.
- Compile warnings note that `ldpc_sraa_encoder`, `ldpc_decoder_simple`, and `ldpc_codec_esim` inherit their timescale from the testbench file; `ldpc_codec_esim` has no explicit time unit/precision. These are benign but should be fixed by adding `` `timescale 1ns/1ps `` to each source file.

---

## 7. eSim Test Schematic and Output Waveform

### 7.1 eSim Test Schematic

The `ldpc_codec_esim` top is wrapped in an eSim test schematic exposing the public ports. The schematic contains:

- **Clock source** → `clk0`.
- **Reset source** → `rst0` (held low briefly, then released).
- **ADC bridges** → `data_in[15:0]` (per-bit), `data_in_valid`.
- **DAC bridges** → `data_out[7:0]` (per-bit), `data_out_valid`, `done`.

> **Bus-bridging note:** The eSim flow can reject packed bus vectors bridged as a single analog node ("zero length vector / cannot be both analog and digital"). If that occurs, split each bus into per-bit ADC/DAC bridges (as shown in the schematic capture). Digital-to-digital connections between NgVeri-converted blocks do not need bridges.

![eSim test schematic](esim_test_schematic.png)

*Figure 7.1 — eSim test schematic for `ldpc_codec_esim`. Virtual clock and reset, per-bit ADC/DAC bridges for the data and control interfaces.*

### 7.2 Output Waveform

![eSim output waveform](output_waveform.png)

*Figure 7.2 — eSim waveform capture (0–1.6 ms window). `data_out0`–`data_out7` show the byte-serial output bus toggling; `data_out_valid` pulses for each valid byte; `done` pulses after the final byte. `net_u14_in1` is the ~100 kHz clock; `net_u14_in2` is the reset (low at t = 0, released shortly after); `net_u14_in3` is the `data_in_valid` stimulus.*

**Verified behavior from the capture:**

- **Clock (`net_u14_in1`)**: ~100 kHz — matches the test clock.
- **Reset (`net_u14_in2`)**: Low at t = 0, released shortly after.
- **Data output (`data_out0`–`data_out7`)**: Toggles during output windows; `data_out_valid` pulses align with valid byte windows.
- **`data_out_valid`**: Pulses for each valid output byte.
- **`done`**: Pulses after the final byte of each operation.

**Waveform verification result:** ✅ **PASS**

- Byte-serial output framing is visible on `data_out_valid` / `done`.
- Output data lane activity is consistent with returning the expected message bytes (`0x5A`, `0x3C`).
- Status and completion behavior matches the simulation log in §6.

**Latency observation:**

```
clk0                _|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_
rst0                __|‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾
data_in_valid       __|‾‾‾|_________________
data_out_valid      ________|‾|___|‾|_______
done                ______________|‾|_______
data_out[7:0]       --------<B0>---<B1>-----
                             ↑      ↑
                         byte 0  byte 1
```

### 7.3 How to reproduce in eSim

1. Create a new eSim project and add the Verilog sources listed in the Appendix.
2. Convert the top-level `ldpc_codec_esim` through NgVeri to produce the code model.
3. Create a test schematic, instantiate `ldpc_codec_esim`, and attach virtual clock, reset, and ADC/DAC bridges as shown in Figure 7.1.
4. Drive `data_in_valid` and `data_in[15:0]` with the message stimulus (`0x5A3C`).
5. Run the transient simulation and probe `clk0`, `rst0`, `data_in[15:0]`, `data_in_valid`, `data_out[7:0]`, `data_out_valid`, and `done`.
6. Confirm byte-serial output framing (`data_out_valid`/`done`) and output data lanes match the §6 test results.

---

## Appendix: File Manifest

| File | Description |
|---|---|
| `ldpc_codec_esim.v` | Internal IP top: instantiates and connects the encoder and decoder; defines the data and control interfaces |
| `ldpc_sraa_encoder.v` | SRAA LDPC encoder: 16-bit message → 32-bit systematic codeword |
| `ldpc_decoder_simple.v` | Simple LDPC decoder: 32-bit codeword → 16-bit message, single-bit error correction |
| `ldpc_codec_esim_tb.v` | Explicit testbench: 4 tests (encode, clean decode, corrected decode, all 1-bit errors) |
| `docs/esim_test_schematic.png` | eSim test schematic capture |
| `docs/output_waveform.png` | eSim waveform capture |
| `README.md` | This document |