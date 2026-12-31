# Softmax/GELU Unit (`softmax_gelu_unit`) — README

> Modeled on the structure and tone of the `pcie_ep_lite` / `ldpc_codec_esim` README. The IP name is `softmax_gelu_unit`; `softmax_gelu_unit` is the internal IP top, and the eSim flow wraps it through NgVeri so it can be instantiated in a mixed-signal test schematic.

---

## 1. IP Description and Purpose

`softmax_gelu_unit` is a synthesizable neural-network activation subsystem, implemented in Verilog-2001. It integrates a 4-element Softmax engine and a 4-element GELU engine behind a single, simulation-friendly top-level port list.

The IP is intended as a reusable, eSim / NgVeri-compatible model of an activation datapath: the same core serves both Softmax normalization (`y_i = exp(x_i) / Σ exp(x_j)`) and GELU activation (`y_i = 0.5·x_i·(1 + tanh(√(2/π)·(x_i + 0.044715·x_i³)))`), with serialized 16-bit input/output words.

**Hierarchy.** The IP is organized in two layers:
- `softmax_gelu_unit` — the **internal IP top**. It defines the data and control interfaces and contains the Softmax and GELU datapaths.
- The leaf engines — Softmax engine and GELU engine.

**Purpose:** a reusable activation model for the eSim / NgVeri mixed-signal flow. The core accepts four 16-bit input values (`x_in0`–`x_in3`), computes either the Softmax or GELU result for each element, and emits four 16-bit outputs (`y_out0`–`y_out3`) plus `out_valid`, `busy`, and `done` status.

**Design intent:**
- Unified top-level (`softmax_gelu_unit`) exposing the unit to the eSim test schematic through a small, bridge-friendly port list.
- 4-element vector (`N=4`), 16-bit data width (`DW=16`).
- Mode select (`mode0`): Softmax vs GELU.
- Single clock domain (`clk0`), active-low reset (`rst_n0`).
- Pure Verilog-2001 for NgVeri conversion.

---

## 2. Functional Specifications

| Parameter | Value |
|---|---|
| IP name | `softmax_gelu_unit` |
| Internal IP top | `softmax_gelu_unit` |
| Softmax engine | Softmax datapath (4 elements) |
| GELU engine | GELU datapath (4 elements) |
| Vector length (`N`) | 4 |
| Data width (`DW`) | 16 bits |
| Mode select | `mode0` |
| Clock | Single clock domain (`clk0`) |
| Reset | Active-low (`rst_n0`) |
| Status outputs | `out_valid0`, `busy0`, `done0` |
| Data inputs | `x_in0`–`x_in3` (16 bits each) |
| Data outputs | `y_out0`–`y_out3` (16 bits each) |
| Testbench | `softmax_gelu_unit_tb.v` (top `softmax_gelu_unit_tb`) |

**Value representation:**

```
Input vector:   4 × 16-bit signed values (e.g. -1.0, 0.0, 1.0, 2.0)
Softmax output: 4 × 16-bit normalized probabilities (sum ≈ 1.0)
GELU output:    4 × 16-bit activated values
Mode:            mode0 selects Softmax or GELU
```

**Mode map (configuration):**

| Config | Operation | Notes |
|---|---|---|
| `mode0` | Softmax / GELU select | Selects which activation datapath is active |
| `busy0` | Operation in progress | High while the engine is computing |
| `out_valid0` | Output valid | Qualifies `y_out0`–`y_out3` |
| `done0` | Operation complete | Pulses after the result is emitted |

**Special values:**

The testbench exercises 13 directed vectors plus 500 random Softmax vectors and 500 random GELU vectors. Directed cases cover ascending, mixed, all-zero, all-one, all-max (`7.999756`), all-min (`-8.000000`), wide-spread, GELU basic/neg/pos/all-zero/extremes/small inputs, and Softmax all-one/all-max/all-min. Total: **4052 checks, 0 failed**.

---

## 3. Input/Output Descriptions

### 3.1 `softmax_gelu_unit` top ports

| Signal | Dir | Width | Description |
|---|---|---|---|
| `clk0` | in | 1 | System clock |
| `rst_n0` | in | 1 | Active-low reset |
| `mode0` | in | 1 | Mode select (Softmax / GELU) |
| `x_in0` | in | 16 | Input element 0 |
| `x_in1` | in | 16 | Input element 1 |
| `x_in2` | in | 16 | Input element 2 |
| `x_in3` | in | 16 | Input element 3 |
| `y_out0` | out | 16 | Output element 0 |
| `y_out1` | out | 16 | Output element 1 |
| `y_out2` | out | 16 | Output element 2 |
| `y_out3` | out | 16 | Output element 3 |
| `out_valid0` | out | 1 | Output data valid |
| `busy0` | out | 1 | Operation in progress |
| `done0` | out | 1 | Operation complete |

### 3.2 Internal modules

`softmax_gelu_unit` is the internal IP top instantiated in the eSim test schematic. It exposes the data (`x_in*` / `y_out*`) and control (`mode0` / `out_valid0` / `busy0` / `done0`) interfaces and contains the Softmax and GELU datapaths.

**Protocol notes:**
- `rst_n0` is active-low and must be released before any transaction.
- `mode0` selects the active activation datapath.
- `busy0` is asserted while the engine is computing.
- `out_valid0` qualifies the output vector `y_out0`–`y_out3`.
- `done0` pulses after the result has been emitted.
- Outputs are emitted as a full 4-element vector (per-element `y_out0`–`y_out3`), not byte-serial.

---

## 4. Block Diagram

```mermaid
flowchart LR
    subgraph TOP["softmax_gelu_unit (internal IP top)"]
        direction LR
        SM["Softmax engine<br/>4-element normalization"]
        GE["GELU engine<br/>4-element activation"]
    end

    XIN["x_in0..x_in3[15:0]<br/>mode0"] --> TOP
    SM --> YOUT["y_out0..y_out3[15:0]<br/>out_valid0 / busy0 / done0"]
    GE --> YOUT
    CLK["clk0 / rst_n0"] --> TOP
```

**Module summary:**

| Module | Function | Style |
|---|---|---|
| `softmax_gelu_unit` | Internal IP top: defines the data and control interfaces; contains the Softmax and GELU datapaths | structural |
| Softmax engine | 4-element Softmax: `exp(x_i) / Σ exp(x_j)` | sequential |
| GELU engine | 4-element GELU: `0.5·x·(1 + tanh(√(2/π)·(x + 0.044715·x³)))` | sequential |
| `softmax_gelu_unit_tb.v` | Self-checking testbench: 13 directed vectors + 500+500 random stress vectors | testbench |

**Latency / throughput summary:**

| Operation | Notes |
|---|---|
| Softmax (4 elements) | Normalizes 4 inputs; outputs sum to ≈ 1.0 |
| GELU (4 elements) | Applies GELU to 4 inputs |
| Directed tests | 13 vectors (T1–T13) |
| Random stress | 500 Softmax + 500 GELU vectors |
| Total checks | 4052 passed, 0 failed |

---

## 5. Working Principle

**5.1 Hierarchy.** `softmax_gelu_unit` is the module converted through NgVeri and instantiated in the eSim test schematic. It contains the Softmax and GELU datapaths and the interconnect between them. Nothing in the top depends on the testbench; the testbench only drives and checks the public port list.

**5.2 Softmax.** The Softmax engine accepts four 16-bit inputs `x_in0`–`x_in3` and computes `y_i = exp(x_i) / Σ_j exp(x_j)`. The testbench checks ascending, mixed, zero, all-one, all-max, all-min, and wide-spread inputs. Because the sum of exponentials is normalized, the four outputs sum to approximately 1.0.

**5.3 GELU.** The GELU engine accepts four 16-bit inputs and computes the Gaussian Error Linear Unit activation, `0.5·x·(1 + tanh(√(2/π)·(x + 0.044715·x³)))`. The testbench checks basic, negative, positive, all-zero, extreme (`-8.0` to `7.999756`), and small (`0.05`–`0.30`) inputs.

**5.4 Output framing.** The result vector is presented on `y_out0`–`y_out3` with `out_valid0` qualifying the outputs. `busy0` is high while the engine is computing, and `done0` pulses after the result is emitted. The eSim waveform (Figure 7.2) shows `out_valid`/`done` framing the output window while `y_out0`–`y_out15` transition.

**5.5 Reset behavior.** `rst_n0` is active-low. All implemented registers are initialized in the `if (!rst_n0)` branch — no `initial` blocks, which do not survive NgVeri conversion. Reset returns the unit to idle.

**5.6 Timescale note.** The compile log warns that the testbench design elements have no explicit time unit/precision (`module _dump declared here: _dump_softmax_gelu_unit_tb.v:1`). This is benign but should be fixed by adding `` `timescale 1ns/1ps `` to each source file.

---

## 6. Simulation/Test Results

The self-checking testbench `softmax_gelu_unit_tb.v` (top `softmax_gelu_unit_tb`) exercises the unit through its public interface. The simulation log is the primary verification evidence.

**How to run:**

```
sim softmax_gelu_unit
```

**Test coverage (13 directed + 2 random stress suites):**

| Test | Input | Result |
|---|---|---|
| T1 | Softmax ascending `-1.0 0.0 1.0 2.0` | ✅ PASS |
| T2 | Softmax mixed `0.0 -0.5 2.0 1.0` | ✅ PASS |
| T3 | Softmax zero `0.0 0.0 0.0 0.0` | ✅ PASS |
| T4 | GELU basic `2.0 -1.0 1.0 0.0` | ✅ PASS |
| T5 | GELU neg `-4.0 -3.0 -2.0 -1.0` | ✅ PASS |
| T6 | GELU pos `4.0 3.0 2.0 1.0` | ✅ PASS |
| T7 | GELU all-zero `0.0 0.0 0.0 0.0` | ✅ PASS |
| T8 | Softmax all-one `1.0 1.0 1.0 1.0` | ✅ PASS |
| T9 | Softmax all-max `7.999756 ×4` | ✅ PASS |
| T10 | Softmax all-min `-8.0 ×4` | ✅ PASS |
| T11 | Softmax wide-spread `4.0 -8.0 0.0 7.999756` | ✅ PASS |
| T12 | GELU extremes `1.0 0.0 -8.0 7.999756` | ✅ PASS |
| T13 | GELU small `0.300049 0.199951 0.100098 0.050049` | ✅ PASS |
| Random | Softmax stress (500 vectors) | ✅ PASS |
| Random | GELU stress (500 vectors) | ✅ PASS |

**Observed console output (from the log):**

```
 Softmax/GELU serialized TB  (N=4, DW=16)
[T1] Softmax  asc  x = -1.000000 0.000000 1.000000 2.000000
...
[T13] GELU     gelu-small  x = 0.300049 0.199951 0.100098 0.050049
-------------------------------------------------
 Random softmax stress (500 vectors)
 Random GELU    stress (500 vectors)
=================================================
 RESULTS:  4052 passed, 0 failed  (4052 checks)
  *** ALL TESTS PASSED ***
softmax_gelu_unit_tb.v:320: $finish called at 151976000 (1ps)
```

**Notes on the testbench:**
- T1–T3 and T8–T11 validate the Softmax engine across ordered, mixed, and boundary inputs (including the 16-bit representation extremes `-8.0` and `7.999756`).
- T4–T7, T12, T13 validate the GELU engine across positive, negative, zero, extreme, and small inputs.
- The random stress suites add 500 Softmax vectors and 500 GELU vectors.
- Compile warnings note that the testbench `_dump` module has no explicit time unit/precision; benign, but should be fixed by adding `` `timescale 1ns/1ps ``.

---

## 7. eSim Test Schematic and Output Waveform

### 7.1 eSim Test Schematic

The `softmax_gelu_unit` top is wrapped in an eSim test schematic exposing the public ports. The schematic contains:

- **Clock source** (`Vclk`) → `clk0` (via `adc_bridge_2` `U2`).
- **Reset source** (`Vrst`) → `rst_n0` (via `adc_bridge_2` `U3`, held low briefly, then released).
- **Mode source** (`Vmode`) → `mode0` (via `adc_bridge_4` `U4`).
- **ADC bridges** → `x_in0`–`x_in3` (via `adc_bridge_4` `U4`, per-bit).
- **DAC bridges** → `y_out0`–`y_out15` (via two `dac_bridge_8` blocks `U5`/`U6`, per-bit), and `out_valid0`, `busy0`, `done0` (via `dac_bridge_3` `U7`).
- **Probe** `U10` on `clk0`; **plot** `U28` on `clk0`.

> **Bus-bridging note:** The eSim flow can reject packed bus vectors bridged as a single analog node ("zero length vector / cannot be both analog and digital"). If that occurs, split each bus into per-bit ADC/DAC bridges (as shown in the schematic capture). Digital-to-digital connections between NgVeri-converted blocks do not need bridges.

![eSim test schematic](esim_test_schematic.png)

*Figure 7.1 — eSim test schematic for `softmax_gelu_unit`. Virtual clock, reset, and mode sources; per-bit ADC/DAC bridges for the data and control interfaces.*

### 7.2 Output Waveform

![eSim output waveform](output_waveform.png)

*Figure 7.2 — eSim waveform capture (0–250 ns window). `y_out0`–`y_out15` show the output vector transitioning; `out_valid` pulses for the valid result window; `done` pulses after the result; `busy` is high during computation. `clk` is ~99.3 MHz; `rst_n` is low at t = 0, released shortly after.*

**Verified behavior from the capture:**

- **Clock (`clk`)**: ~99.3 MHz — matches the test clock.
- **Reset (`rst_n`)**: Low at t = 0, released shortly after (~t = 18 ns).
- **Busy (`busy`)**: High during the compute window (~t = 85–165 ns).
- **Output data (`y_out0`–`y_out15`)**: Transition during the output window; `out_valid` pulses align with the valid result.
- **`out_valid`**: Pulses for the valid output window (~t = 135–170 ns).
- **`done`**: Pulses after the result is emitted (~t = 165 ns).

**Waveform verification result:** ✅ **PASS**

- Output framing is visible on `out_valid` / `busy` / `done`.
- Output data lane activity is consistent with returning the expected activation vector.
- Status and completion behavior matches the simulation log in §6.

**Latency observation:**

```
clk0                _|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_
rst_n0              __|‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾
busy0               ________|‾‾‾‾‾‾‾‾|______
out_valid0          ______________|‾‾‾|______
done0               ________________|‾|______
y_out0..y_out3      --------<result vector>---
```

### 7.3 How to reproduce in eSim

1. Create a new eSim project and add the Verilog sources listed in the Appendix.
2. Convert the top-level `softmax_gelu_unit` through NgVeri to produce the code model.
3. Create a test schematic, instantiate `softmax_gelu_unit`, and attach virtual clock, reset, mode, and ADC/DAC bridges as shown in Figure 7.1.
4. Drive `mode0` and `x_in0`–`x_in3` with the input vector stimulus (e.g. `-1.0, 0.0, 1.0, 2.0` for Softmax; `2.0, -1.0, 1.0, 0.0` for GELU).
5. Run the transient simulation and probe `clk0`, `rst_n0`, `mode0`, `x_in0`–`x_in3`, `y_out0`–`y_out3`, `out_valid0`, `busy0`, and `done0`.
6. Confirm output framing (`out_valid0`/`busy0`/`done0`) and output data lanes match the §6 test results.

---

## Appendix: File Manifest

| File | Description |
|---|---|
| `softmax_gelu_unit.v` | Internal IP top: defines the data and control interfaces; contains the Softmax and GELU datapaths |
| `softmax_gelu_unit_tb.v` | Self-checking testbench: 13 directed vectors + 500+500 random stress vectors |
| `docs/esim_test_schematic.png` | eSim test schematic capture |
| `docs/output_waveform.png` | eSim waveform capture |
| `README.md` | This document |