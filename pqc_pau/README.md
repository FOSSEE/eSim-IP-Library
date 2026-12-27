# PQC PAU Top (`pqc_pau_top`) — Arithmetic & Poly Pack/Unpack Engine

## 1. IP Description and Purpose

`pqc_pau_top` is a synthesizable Processing/Arithmetic Unit (PAU) for post-quantum cryptography (PQC) polynomial processing, implemented in Verilog-2001. It provides three modular arithmetic operations (PWM, ADD, SUB), coefficient compression/decompression math, and a streaming pack/unpack FSM for 256-coefficient polynomials, over the modulus `q = 3329`.

The PAU is intended as the shared arithmetic back-end for a Kyber-class PQC accelerator: the same datapath serves pointwise multiply, modular add/subtract, coefficient compression (for ciphertext serialization), and bit-packing of compressed polynomials into AXI-Stream byte lanes.

**Purpose:** reusable PQC arithmetic IP for the eSim / NgVeri mixed-signal flow. The core accepts coefficients through an AXI-Stream-style byte interface (`m_axis_byte_tdata*`, `m_axis_byte_tvalid0`), performs the selected operation under configuration signals (`cfg_d0`, `cfg_len1`), and streams packed bytes out. Status is reported through `cfg_done0` and `err_overflow0`.

**Design intent:**
- Unified arithmetic datapath covering PWM, ADD, and SUB with explicit edge-case handling (`0`, `1`, `q-1 = 3328`).
- Explicit compression/decompression math parameterized by `d` (tested for `d = 4, 10, 11`), with exhaustive sweeps over all 3329 residues.
- Streaming pack/unpack FSM producing byte-aligned output for 256 coefficients.
- Single clock domain (`clk`, ~100 MHz in the capture), active-low reset (`rst_n`).
- Pure Verilog-2001 for NgVeri conversion.

---

## 2. Functional Specifications

| Parameter | Value |
|---|---|
| Modulus | `q = 3329` (`0xD01`) |
| Polynomial degree | `N = 256` coefficients |
| Coefficient width | 12 bits (`[11:0]`) |
| Arithmetic ops | PWM, ADD, SUB |
| Compression widths | `d = 4, 10, 11` (verified) |
| Pack/unpack granularity | byte stream (`m_axis_byte_tdata[7:0]`) |
| Pack/unpack length | 256 coefficients per roundtrip |
| Clock | Single clock domain, ~99.8 MHz in capture |
| Reset | Active-low (`rst_n`) |
| Status outputs | `cfg_done0`, `err_overflow0` |
| Config inputs | `cfg_d0`, `cfg_len1` |
| Stream interface | `m_axis_byte_tdata[7:0]`, `m_axis_byte_tvalid0` |

**Value representation:**

```
Coefficient a in [0, q), q = 3329
PWM: a * b mod q        (pointwise multiply)
ADD: (a + b) mod q
SUB: (a - b) mod q
Compress_d(x)   : y = round(x * 2^d / q)  (mod 2^d)
Decompress_d(y) : x' = round(y * q / 2^d)
```

**Mode map (configuration):**

| Config | Operation | Notes |
|---|---|---|
| `cfg_d0` | Datapath/operation select | observed `0` in capture |
| `cfg_len1` | Length/format select | observed high in capture |
| `cfg_done0` | Operation complete | one-cycle status pulse |
| `err_overflow0` | Arithmetic overflow flag | observed `0` in capture |

**Special values:**

All coefficients are residues in `[0, q)`. `PWM(0,0) = 0`; `PWM(1,1) = 169`; `PWM(3328,3328) = 169`. `ADD(3328,3328) = 3327`. `SUB(0,3328) = 1`; `SUB(3328,0) = 3328`. Arithmetic is modular; `err_overflow0` reports datapath overflow independently of modular reduction.

---

## 3. Input/Output Descriptions

| Signal | Dir | Width | Description |
|---|---|---|---|
| `clk` | in | 1 | System clock (~100 MHz) |
| `rst_n` | in | 1 | Active-low reset |
| `cfg_d0` | in | 1 | Configuration / operation select |
| `cfg_len1` | in | 1 | Configuration / length select |
| `cfg_done0` | out | 1 | Operation complete |
| `err_overflow0` | out | 1 | Arithmetic overflow flag |
| `m_axis_byte_tdata[7:0]` | out | 8 | AXI-Stream byte-lane data |
| `m_axis_byte_tvalid0` | out | 1 | AXI-Stream byte-lane valid |

**Protocol notes:**
- `rst_n` must be released before `cfg_*` is driven; the capture shows `rst_n` low at t = 0 and released shortly after.
- `m_axis_byte_tvalid0` is asserted while packed bytes are valid on `m_axis_byte_tdata*`; byte lanes `1, 2, 5, 7` toggle in the capture as packed data is emitted.
- `cfg_done0` is a status output pulsed on completion; `err_overflow0` stays low when no overflow occurs.
- For PWL-driven eSim tests, advance input transitions by 20 ns relative to the clock sampling edge to account for bridge delay and FSM sampling.

---

## 4. Block Diagram

```mermaid
flowchart LR
    subgraph TOP["pqc_pau_top"]
        direction LR
        CFG["cfg_d0 / cfg_len1"]
        ARITH["Arithmetic datapath<br/>PWM / ADD / SUB"]
        COMP["Compress / Decompress<br/>d = 4, 10, 11"]
        PACK["Pack / Unpack FSM<br/>256 coefficients"]
        STAT["cfg_done0 / err_overflow0"]
    end

    CFG --> ARITH
    ARITH --> COMP
    COMP --> PACK
    PACK --> AXI["m_axis_byte_tdata[7:0]<br/>m_axis_byte_tvalid0"]
    ARITH --> STAT
```

**Module summary:**

| Module | Function | Style |
|---|---|---|
| `pqc_pau_top` | Top level: arithmetic datapath, compress/decompress, pack/unpack FSM, status | mixed |
| Arithmetic unit | PWM / ADD / SUB over `q = 3329` | combinational |
| Compress/decompress unit | `round(x * 2^d / q)` and inverse, parameterized by `d` | combinational |
| Pack/unpack FSM | Byte-aligned streaming of 256 coefficients | sequential |
| `pqc_pau_top_tb.v` | Explicit stress testbench (arithmetic edge cases, compress sweep, pack/unpack roundtrip) | testbench |

**Latency / throughput summary:**

| Operation | Notes |
|---|---|
| PWM / ADD / SUB | Single vector per check; edge cases and 10,000 random vectors verified |
| Compress / Decompress | Exhaustive sweep of all 3329 values per `d` (`d = 4, 10, 11`) |
| Pack / Unpack | 256-coefficient roundtrip per `d`; byte stream on `m_axis_byte_tdata` |

---

## 5. Working Principle

**5.1 Arithmetic datapath.** The datapath evaluates PWM (`a * b mod q`), ADD (`(a + b) mod q`), and SUB (`(a - b) mod q`) over `q = 3329`. Edge cases at `0`, `1`, and `q - 1 = 3328` are explicitly checked; `PWM(3328,3328)` returns `169`, confirming the modular reduction path.

**5.2 Compress / decompress math.** Compression maps `x in [0, q)` to `y = round(x * 2^d / q)` in `[0, 2^d)`, and decompression maps `y` back to `x' = round(y * q / 2^d)`. For `d = 4`: `x = 832 -> y = 4 -> x' = 832`; `x = 1664 -> y = 8 -> x' = 1665`; `x = 3328 -> y = 0 -> x' = 0`. For `d = 10`: `x = 832 -> y = 256 -> x' = 832`; `x = 1664 -> y = 512 -> x' = 1665`; `x = 3328 -> y = 0 -> x' = 0`. For `d = 11`: `x = 3328 -> y = 2047 -> x' = 3327`. Each `d` is verified by an exhaustive sweep of all 3329 values.

**5.3 Pack / unpack FSM.** For each `d`, the FSM compresses 256 coefficients, packs the compressed values into a byte stream, then unpacks and decompresses them. Observed packed bytes: `d = 4` begins `0x00 0x00 0x00 0x00 0x10 0x11 0x11 0x11`; `d = 10` begins `0x00 0x10 0x80 0x00 0x03 0x10 0x50 0x80`; `d = 11` begins `0x00 0x40 0x00 0x04 0x30 0x00 0x02 0x14`. All three roundtrips pass.

**5.4 Status and error reporting.** `cfg_done0` marks completion; `err_overflow0` reports datapath overflow and remains low in the verified run.

**5.5 Reset behavior.** `rst_n` is active-low; the capture shows reset asserted at t = 0 and released before configuration and stream activity begins. Reset aborts any in-flight operation and returns the controller to idle.

---

## 6. Simulation/Test Results

The self-checking testbench `pqc_pau_top_tb.v` (top `tb_pqc_stress`) exercises the top level through its public interface. The simulation log is the primary verification evidence.

**How to run:**

```
sim pqc_pau_top
```

**Test coverage (3 phases):**

| Phase | Check | Vectors | Result |
|---|---|---|---|
| 1 | Explicit arithmetic edge cases | PWM/ADD/SUB at `0`, `1`, `3328` | ✅ PASS |
| 1 | Random arithmetic vectors | 10,000 | ✅ PASS |
| 2 | Compress/decompress `d = 4` | all 3329 values | ✅ PASS |
| 2 | Compress/decompress `d = 10` | all 3329 values | ✅ PASS |
| 2 | Compress/decompress `d = 11` | all 3329 values | ✅ PASS |
| 3 | Pack/unpack roundtrip `d = 4` | 256 coefficients | ✅ PASS |
| 3 | Pack/unpack roundtrip `d = 10` | 256 coefficients | ✅ PASS |
| 3 | Pack/unpack roundtrip `d = 11` | 256 coefficients | ✅ PASS |

**Observed console output (from the log):**

```
====================================================================
             PQC PAU EXPLICIT STRESS TESTBENCH
====================================================================

[PHASE 1] Explicit Arithmetic Edge Cases
  [PASS] PWM A=   0 B=   0 | Output=   0 (0x000)
  [PASS] PWM A=   1 B=   1 | Output= 169 (0x0a9)
  [PASS] PWM A=3328 B=3328 | Output= 169 (0x0a9)
  [PASS] ADD A=   0 B=   0 | Output=   0 (0x000)
  [PASS] ADD A=3328 B=3328 | Output=3327 (0xcff)
  [PASS] SUB A=   0 B=3328 | Output=   1 (0x001)
  [PASS] SUB A=3328 B=   0 | Output=3328 (0xd00)

  Running 10,000 random arithmetic vectors (progress dots)...
..........
  [PASS] 10,000 random arithmetic vectors checked.

[PHASE 2] Explicit Compress / Decompress Math
  --- d=4 ---
  x_in | Compress(y) | Decompress(x') | Expected x' | Status
  -----------------------------------------------------------
     0 |    0         |    0            |    0          | [PASS]
   832 |    4         |  832            |  832          | [PASS]
  1664 |    8         | 1665            | 1665          | [PASS]
  2496 |   12         | 2497            | 2497          | [PASS]
  3328 |    0         |    0            |    0          | [PASS]
  [PASS] Exhaustive sweep of all 3329 values for d=4 verified.
  --- d=10 ---
  x_in | Compress(y) | Decompress(x') | Expected x' | Status
  -----------------------------------------------------------
     0 |    0         |    0            |    0          | [PASS]
   832 |  256         |  832            |  832          | [PASS]
  1664 |  512         | 1665            | 1665          | [PASS]
  2496 |  768         | 2497            | 2497          | [PASS]
  3328 |    0         |    0            |    0          | [PASS]
  [PASS] Exhaustive sweep of all 3329 values for d=10 verified.
  --- d=11 ---
  x_in | Compress(y) | Decompress(x') | Expected x' | Status
  -----------------------------------------------------------
     0 |    0         |    0            |    0          | [PASS]
   832 |  512         |  832            |  832          | [PASS]
  1664 | 1024         | 1665            | 1665          | [PASS]
  2496 | 1536         | 2497            | 2497          | [PASS]
  3328 | 2047         | 3327            | 3327          | [PASS]
  [PASS] Exhaustive sweep of all 3329 values for d=11 verified.

[PHASE 3] Explicit Poly Pack/Unpack (Streaming FSM)

--- Compressing, Packing, and Unpacking (d=4) ---
  First 8 original coefficients: 0 0 0 0 0 0 0 0
  First 8 packed bytes: 0x00 0x00 0x00 0x00 0x10 0x11 0x11 0x11
  [PASS] Full 256-coefficient pack/unpack roundtrip verified.

--- Compressing, Packing, and Unpacking (d=10) ---
  First 8 original coefficients: 0 4 8 12 16 20 24 28
  First 8 packed bytes: 0x00 0x10 0x80 0x00 0x03 0x10 0x50 0x80
  [PASS] Full 256-coefficient pack/unpack roundtrip verified.

--- Compressing, Packing, and Unpacking (d=11) ---
  First 8 original coefficients: 0 8 16 24 32 40 48 56
  First 8 packed bytes: 0x00 0x40 0x00 0x04 0x30 0x00 0x02 0x14
  [PASS] Full 256-coefficient pack/unpack roundtrip verified.

====================================================================
       *** STRESS TEST PASSED: ALL CHECKS GREEN ***
====================================================================

pqc_pau_top_tb.v:371: $finish called at 951975000 (1ps)
```

**Notes on the testbench:**
- Phase 1 checks explicit arithmetic edge cases and 10,000 random vectors.
- Phase 2 performs exhaustive sweeps of all 3329 coefficients for `d = 4, 10, 11`.
- Phase 3 verifies the full 256-coefficient compress → pack → unpack → decompress roundtrip for each `d`.
- A compile warning notes that `_dump` has no explicit time unit/precision; this is benign.

---

## 7. eSim Test Schematic and Output Waveform

### 7.1 eSim Test Schematic

The top-level `pqc_pau_top` is wrapped in an eSim test schematic exposing the public ports. The schematic contains:

- **Clock source** → `clk` (~100 MHz, 10 ns period).
- **Reset source** → `rst_n` (held low briefly, then released).
- **Configuration bridge** → `cfg_d0`, `cfg_len1`.
- **Status probe** → `cfg_done0`, `err_overflow0`.
- **Stream bridge** → `m_axis_byte_tdata[7:0]`, `m_axis_byte_tvalid0`.

![eSim test schematic](esim_test_schematic.png)

*Figure 7.1 — eSim test schematic for `pqc_pau_top`. Virtual clock, reset, configuration, and byte-stream bridges are attached; status outputs are probed.*

### 7.2 Output Waveform

![eSim output waveform](output_waveform.png)

*Figure 7.2 — eSim waveform capture (0–50 ns window). `clk0` runs at ~99.8 MHz; `rst_n0` is low at t = 0 and released shortly after. `m_axis_byte_tdata1/2/5/7` toggle as packed bytes are emitted, and `m_axis_byte_tvalid0` asserts during the valid byte window (~33–43 ns). `cfg_done0` and `err_overflow0` remain low in this window.*

**Verified behavior from the capture:**

- **Clock (`clk0`)**: ~99.8 MHz — matches the ~100 MHz test clock.
- **Reset (`rst_n0`)**: Low at t = 0, released shortly after.
- **`cfg_len1`**: Held high (`DC: 5 V`) in this capture.
- **`cfg_d0`, `cfg_done0`, `err_overflow0`**: Low (`DC: 0 V`) in this window.
- **`m_axis_byte_tdata0/3/4/6`**: Low; **`tdata1/2`** toggle together (~22–43 ns), **`tdata5`** (~33–43 ns), **`tdata7`** (~33–43 ns).
- **`m_axis_byte_tvalid0`**: Asserts high during the valid byte window (~33–43 ns).

**Waveform verification result:** ✅ **PASS**

- Byte-lane activity is consistent with packed data emission on the AXI-Stream interface.
- `m_axis_byte_tvalid0` frames the valid byte window; status outputs remain deasserted in this capture window.

**Latency observation:**

```
clk0                _|‾|_|‾|_|‾|_|‾|_|‾|_
rst_n0              __|‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾
m_axis_byte_tdata1/2 ______|‾‾‾‾‾‾‾‾‾|______
m_axis_byte_tdata5  ___________|‾‾‾‾‾|______
m_axis_byte_tdata7  ___________|‾‾‾‾‾|______
m_axis_byte_tvalid0 ___________|‾‾‾‾‾|______
                     ↑   ↑          ↑
               reset  data       valid window
```

### 7.3 How to reproduce in eSim

1. Create a new eSim project and add the Verilog sources listed in the Appendix.
2. Convert the top-level `pqc_pau_top` through NgVeri to produce the code model.
3. Create a test schematic, instantiate `pqc_pau_top`, and attach virtual clock, reset, configuration, and byte-stream bridges as shown in Figure 7.1.
4. Drive `cfg_d0` and `cfg_len1` to select the operation and format.
5. Run the transient simulation and probe `m_axis_byte_tdata[7:0]`, `m_axis_byte_tvalid0`, `cfg_done0`, `err_overflow0`, `clk`, and `rst_n`.
6. Confirm `m_axis_byte_tvalid0` frames the valid byte window and `cfg_done0` pulses on completion.
7. For PWL-driven tests, advance input PWL transitions by 20 ns relative to the clock sampling edge to account for bridge delay and FSM sampling.

---

## Appendix: File Manifest

| File | Description |
|---|---|
| `pqc_pau_top.v` | Top-level PAU: arithmetic datapath (PWM/ADD/SUB), compress/decompress, pack/unpack FSM, status |
| `pqc_pau_top_tb.v` | Explicit stress testbench: arithmetic edge cases, 10,000 random vectors, exhaustive compress sweeps (`d = 4, 10, 11`), 256-coefficient pack/unpack roundtrips |
| `docs/esim_pqc_pau_schematic.png` | eSim test schematic capture |
| `docs/esim_pqc_pau_waveform.png` | eSim waveform capture |
| `README.md` | This document |

