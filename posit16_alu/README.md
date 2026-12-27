# POSIT16 Arithmetic Logic Unit (`dsp_posit16_unit`)

# POSIT16 Arithmetic Logic Unit (`dsp_posit16_unit`)

## 1. IP Description and Purpose

`dsp_posit16_unit` is a synthesizable POSIT16 arithmetic core implemented in Verilog-2001. It implements five operations over the posit number type (es = 2, 16-bit word): add, subtract, multiply, divide, and compare.

Posit is a tapered-precision number format proposed as an alternative to IEEE-754. The regime field has variable length, so the precision available to represent a value varies with the value itself. POSIT16 (es = 2) provides a dynamic range of approximately 2⁻⁵⁶ to 2⁵⁶ with tapered precision, making it suitable for numerical, DSP, and machine-learning workloads.

**Purpose:** reusable arithmetic IP for the eSim / NgVeri mixed-signal flow. The core decodes POSIT16 operands into an internal sign / scale / 24-bit significand representation, executes the arithmetic in dedicated functional units, and re-encodes the result to POSIT16. A unified `start` / `done` handshake and a 3-bit opcode select provide a clean interface for integration.

**Design intent:**
- Decode–compute–encode architecture with one module per functional unit.
- Single clock domain, active-low reset, pure Verilog-2001 for NgVeri conversion.
- Explicit handling of special posit values: zero (`0x0000`) and NaR (`0x8000`).
- Variable latency: 2 cycles for combinational fast paths, 24-cycle divider core for division.
- Unified start/done handshake with comparison, zero, and NaR status flags.


## 2. Functional Specifications

| Parameter | Value |
|---|---|
| Number format | POSIT16, es = 2, 16-bit word |
| Operations | 5: add, subtract, multiply, divide, compare |
| Opcode width | 3 bits (`op[2:0]`) |
| Operand width | 16 bits each (`a[15:0]`, `b[15:0]`) |
| Result width | 16 bits (`y[15:0]`) |
| Internal significand | 24 bits (implicit 1 + 23 fraction bits) |
| Internal scale | 9-bit signed (`regime·4 + exponent`) |
| Fraction candidate field | 13 bits in decoder, left-aligned into the 24-bit significand |
| Multiplier product | 48 bits (24 × 24) |
| Adder datapath | 26 bits (24 significand + guard + carry) |
| Divider iterations | 22 (restoring division), 24-cycle core latency |
| Rounding | Truncation (round toward zero) |
| Throughput | 1 operation per 2 cycles (fast path); 1 per 24–26 cycles (divide) |
| Reset | Active-low (`rst_n`) |
| Clock | Single clock domain |
| eSim code model | 60 pins (38 inputs, 22 outputs) |

**Difference equation / value representation:**

```
value = (-1)^s · useed^k · 2^e · (1 + f),   useed = 2^(2^es) = 16 for es = 2
scale = k · 4 + e
```

**Opcode map:**

| Opcode | Operation |
|---|---|
| `3'b000` | Addition |
| `3'b001` | Subtraction |
| `3'b010` | Multiplication |
| `3'b011` | Division |
| `3'b100` | Comparison |

Opcodes `3'b101`–`3'b111` are reserved; the controller returns `y = 0x0000` and asserts `done`.

**Special values:**

| Encoding | Meaning |
|---|---|
| `0x0000` | Zero |
| `0x8000` | NaR (Not a Real) |

NaR inputs propagate to a NaR output with `nar_out = 1` across all five operations. Divide-by-zero (`b = 0`, `a ≠ 0` or `a = 0`) produces NaR (`y = 0x8000`, `nar_out = 1`). Overflow/underflow saturation is not implemented in this revision.

---

## 3. Input/Output Descriptions

| Signal | Dir | Width | Description |
|---|---|---|---|
| `clk` | in | 1 | System clock |
| `rst_n` | in | 1 | Active-low reset |
| `start` | in | 1 | Operation start request (pulse) |
| `op` | in | 3 | Operation select (0–4 legal) |
| `a` | in | 16 | Operand A, POSIT16 |
| `b` | in | 16 | Operand B, POSIT16 |
| `y` | out | 16 | Result, POSIT16 |
| `cmp_gt` | out | 1 | Comparison: A > B |
| `cmp_eq` | out | 1 | Comparison: A == B |
| `cmp_lt` | out | 1 | Comparison: A < B |
| `zero_out` | out | 1 | Zero condition flag |
| `nar_out` | out | 1 | NaR condition flag |
| `done` | out | 1 | Operation complete (1-cycle pulse) |

**Protocol notes:**
- `start` is sampled on the rising clock edge. It should be a one-cycle pulse, or held low before the FSM returns to IDLE, to avoid retriggering.
- `done` is asserted for exactly one cycle. `y` and all status flags are valid in the cycle `done` is high.
- For add, subtract, multiply, and compare, `done` asserts 2 cycles after `start`.
- For divide, `done` asserts approximately 25–26 cycles after `start` (24-cycle divider core plus 2 top-level FSM cycles).
- Comparison flags `cmp_gt`, `cmp_eq`, `cmp_lt` are cleared at the beginning of every operation; they are valid only for a compare operation.
- `zero_out` semantics: for add/subtract, the result is zero or an input is zero; for multiply/divide, an input is zero (or divide-by-zero via `nar_out`); for compare, `zero_out` reflects `cmp_eq`.

---

## 4. Block Diagram

```mermaid
flowchart LR
    subgraph TOP["dsp_posit16_unit"]
        direction LR
        DEC["posit16_decode x2<br/>16b → sign/scale/sig<br/>+ zero/NaR detect"]
        ADD["posit16_adder<br/>26-bit align/add/sub<br/>combinational"]
        MUL["posit16_multiplier<br/>24×24 → 48-bit<br/>combinational"]
        CMP["posit16_comparator<br/>gt / eq / lt<br/>combinational"]
        DIV["posit16_divider<br/>restoring, 22 iter<br/>sequential FSM"]
        ENC["posit16_encode<br/>sign/scale/sig → 16b"]
        FSM["Top-level FSM<br/>T_IDLE / T_DIV / T_DONE"]
    end

    A["a[15:0]"] --> DEC
    B["b[15:0]"] --> DEC
    DEC --> ADD
    DEC --> MUL
    DEC --> CMP
    DEC --> DIV
    ADD --> ENC
    MUL --> ENC
    DIV --> ENC
    CMP --> FSM
    FSM --> ENC
    ENC --> Y["y[15:0]"]
    FSM --> FLAGS["cmp_gt/eq/lt<br/>zero_out / nar_out<br/>done"]
```

**Module summary:**

| Module | Function | Style |
|---|---|---|
| `posit16_decode.v` | 16-bit posit → sign, 9-bit scale, 24-bit significand; zero/NaR detection | combinational |
| `posit16_encode.v` | sign, scale, 24-bit significand → 16-bit posit | combinational |
| `posit16_adder.v` | Align, add/subtract, normalize | combinational |
| `posit16_multiplier.v` | 24×24 multiply, normalize | combinational |
| `posit16_divider.v` | Restoring division, 22 iterations | sequential FSM |
| `posit16_comparator.v` | Compare decoded operands | combinational |
| `dsp_posit16_unit.v` | Top-level FSM, result mux, flag registration | mixed |

**Pipeline / latency summary:**

| Operation | Latency (start → done) | Notes |
|---|---|---|
| Add / Subtract | 2 cycles | Combinational adder, registered result |
| Multiply | 2 cycles | Combinational multiplier, registered result |
| Compare | 2 cycles | Flags registered in T_IDLE → T_DONE |
| Divide | ~25–26 cycles | Divider core 24 cycles + 2 FSM cycles |

---

## 5. Working Principle

**5.1 Decoding.**
`posit16_decode` extracts the sign bit, scans the variable-length regime field to compute the regime value `k` and terminator position, reads the 2-bit exponent, and left-aligns the remaining fraction bits into a 13-bit candidate field. It forms a 24-bit significand `{0, 1, frac_13, 9'b0}` and a 9-bit signed scale `4k + e`. Zero (`0x0000`) and NaR (`0x8000`) are detected explicitly.

**5.2 Encoding.**
`posit16_encode` reverses the process: it computes `regime = scale >>> 2` and `exp = scale[1:0]`, emits the regime run and terminator, then the 2 exponent bits, then up to 12 fraction bits from the significand, truncating whatever does not fit. Zero and NaR inputs produce `0x0000` and `0x8000` directly.

**5.3 Addition / subtraction.**
`posit16_adder` decodes both operands, aligns the significands by shifting the smaller-scale operand right, adds or subtracts in 26-bit sign-magnitude form, normalizes the result by finding the leading 1 position, adjusts the scale, and passes the result to the encoder. Subtraction is selected by `sub_flag = (op == 3'b001)`, which flips the sign of operand B before the add.

**5.4 Multiplication.**
`posit16_multiplier` multiplies the two 24-bit significands to a 48-bit product, finds the leading 1 position, shifts the product to normalize the significand to bit 22, and computes `scale_out = ea + eb + P − 44`. Sign is the XOR of the operand signs.

**5.5 Division.**
`posit16_divider` implements restoring division. On `start`, it loads the dividend significand into the remainder register and compares against the divisor significand to set the leading quotient bit. It then iterates 22 times, shifting the remainder and conditionally subtracting the divisor. A final state encodes the quotient and scale `ea − eb`, with a one-bit scale adjustment when the dividend significand is smaller than the divisor. Div-by-zero sets `nar_r` and produces NaR.

**5.6 Comparison.**
`posit16_comparator` decodes both operands and compares sign, then scale, then significand, inverting the ordering for negative operands. Zero and NaR are handled explicitly: two zeros compare equal; zero against a positive value gives less-than; zero against a negative value gives greater-than; any NaR leaves all three flags low (unordered).

**5.7 Top-level control.**
`dsp_posit16_unit` uses a three-state FSM:

| State | Function |
|---|---|
| `T_IDLE` | Wait for `start`; latch result and flags for combinational ops; start the divider for `op = 011` |
| `T_DIV` | Wait for `div_done`; latch divider result, NaR, and zero flags |
| `T_DONE` | Assert `done` for one cycle, return to `T_IDLE` |

Comparison flags are cleared at the beginning of every operation. The divider start signal is gated: `div_start = start && (op == 3'b011)`, so the divider is not triggered by non-divide operations.

**5.8 Reset behavior.**
`rst_n` is active-low. It resets the top-level FSM to `T_IDLE`, clears `y`, `done`, all comparison flags, `zero_out`, and `nar_out`, and resets the divider FSM to its IDLE state. Asserting reset during a division aborts the division and returns the controller to IDLE.

---

## 6. Simulation/Test Results

The self-checking testbench `dsp_posit16_unit_stress_tb.v` exercises the top level through its public interface only. It prints `PASS`/`FAIL` per vector and a final summary.

**How to run (Icarus Verilog):**

```
iverilog -o stress.vvp \
    posit16_decode.v \
    posit16_encode.v \
    posit16_adder.v \
    posit16_multiplier.v \
    posit16_divider.v \
    posit16_comparator.v \
    dsp_posit16_unit.v \
    dsp_posit16_unit_stress_tb.v
vvp stress.vvp
```

**Test coverage (27 vectors):**

| Category | Vectors | Expected | Result |
|---|---|---|---|
| Baseline add / sub / mul / div / cmp | 0–9 | POSIT16 results | ✅ 10/10 |
| Comparator eq / lt | 10–12 | `cmp_eq`, `cmp_lt` | ✅ 3/3 |
| Negative operands | 13–15 | `0xC000`, `zero` | ✅ 3/3 |
| Zero operands | 16–19 | pass-through zero rules | ✅ 4/4 |
| NaR propagation (all ops) | 20–23 | `y = 0x8000`, `nar = 1` | ✅ 4/4 |
| Divide by zero | 24 | `y = 0x8000`, `nar = 1`, `zero = 0` | ✅ 1/1 |
| Flag clear across ops | 25–26 | `cmp_gt` cleared | ✅ 2/2 |
| Reset during divide | — | FSM returns to IDLE | ✅ |

**Expected console output (tail):**

```
PASS 20 [ADD NaR+1]: y=8000 gt=0 eq=0 lt=0 zero=0 nar=1
PASS 21 [MUL 1*NaR]: y=8000 gt=0 eq=0 lt=0 zero=0 nar=1
PASS 22 [CMP NaR?1]: y=0000 gt=0 eq=0 lt=0 zero=0 nar=1
PASS 23 [DIV NaR/1]: y=8000 gt=0 eq=0 lt=0 zero=0 nar=1
PASS 24 [DIV 1/0]:   y=8000 gt=0 eq=0 lt=0 zero=0 nar=1
PASS 25 [CMP 2>1 (pre)]: y=0000 gt=1 eq=0 lt=0 zero=0 nar=0
PASS 26 [ADD 1+1 (gt must clear)]: y=4800 gt=0 eq=0 lt=0 zero=0 nar=0
-- reset during divide --
PASS reset-during-divide: FSM returned to IDLE
==== STRESS SUMMARY: 27 vectors, 0 errors ====
```

**Notes on the testbench:**
- `start` is driven for one cycle at `negedge clk` to avoid races with the sampling edge.
- The testbench waits for `done`, then samples `y` and flags one cycle later to let the registered outputs settle.
- A timeout counter guards each vector so a stuck FSM fails loudly instead of hanging.
- The reset-during-divide test asserts `rst_n` mid-division and checks that `y = 0x0000` and `done = 0` after reset.

**Submodule verification:**
Each functional block (decoder, encoder, adder, multiplier, divider, comparator) was tested individually during development. The consolidated 27-vector top-level stress log is the primary verification evidence.

---

## 7. eSim Test Schematic and Output Waveform

### 7.1 eSim Test Schematic

The top-level `dsp_posit16_unit` was wrapped in an eSim test schematic exposing only the public ports. The schematic contains:

- **Clock source** → `clk` (100 MHz, 10 ns period).
- **Reset source** → `rst_n` (held low briefly, then released).
- **Start source** → `start` (periodic pulse).
- **Opcode bridge** → `adc_bridge_3` (U3) driving `op[2:0]`.
- **Operand A bridge** → `adc_bridge_3` (U2) driving `a[15:0]`.
- **Operand B bridge** → `adc_bridge_4` (U6) driving `b[15:0]`.
- **Result bridge** → `dac_bridge_8` (U9) and `dac_bridge_6` (U10) for `y[15:0]`.
- **Flag bridge** → `dac_bridge_6` (U10) for `cmp_gt`, `cmp_eq`, `cmp_lt`, `zero_out`, `nar_out`, `done`.

![eSim test schematic](esim_test_schematic.png)

*Figure 7.1 — eSim test schematic for `dsp_posit16_unit`. The 60-pin code model is instantiated with virtual clock, reset, start, opcode, and operand bridges; result and flag outputs are broken out to DAC bridges.*

### 7.2 Output Waveform

![eSim output waveform](output_waveform.png)

*Figure 7.2 — eSim waveform capture. Operand A is driven to `0x4000` (POSIT16 +1.0, via `a14 = 1.8 V`, all other A bits 0 V). `cmp_gt0` asserts at ~2.7 µs for a compare operation, and `y10..y14` toggle as the result bits change.*

**Verified behavior from the capture:**

- **Clock (`clk0`)**: ~100 MHz, 10 ns period — matches the testbench clock.
- **Reset (`rst_n0`)**: Low at t = 0, released at ~0.05 µs.
- **`start0`**: Periodic narrow pulses, driving operations.
- **`done0`**: Pulses after each start.
- **Operand A**: `a14 = 1.8 V`, all other A bits 0 V → `a = 0x4000` (POSIT16 +1.0).
- **Operand B**: `b0 = 0 V`, all B bits 0 V → `b = 0x0000` (zero).
- **Compare result**: `cmp_gt0` steps high at ~2.7 µs, consistent with `A > B` (1.0 > 0.0).
- **`cmp_eq0` and `cmp_lt0`**: Remain low, consistent with a greater-than result.
- **`zero_out0` and `nar_out0`**: Remain low for this window.
- **Result bits**: `y10..y14` toggle; `y0..y9` and `y15` are quiet.

**Waveform verification result:** ✅ **PASS**

- The compare operation produces `cmp_gt = 1` with `cmp_eq = 0` and `cmp_lt = 0`, matching the expected `A > B` result for `a = 1.0`, `b = 0.0`.
- The operand bridge mapping is confirmed: `a14 = 1.8 V` corresponds to bit 14 of the POSIT16 regime field, making `0x4000` = +1.0.
- `done0` pulses confirm the start/done handshake is operating.

**Latency observation:**

```
clk0            _|‾|_|‾|_|‾|_|‾|_|‾|_
start0          ____|‾|______________
done0           ______|‾|____________
                 ↑   ↑
          start    +2 clocks → done (fast path)
```

For divide, the waveform window does not capture a complete division; the RTL log confirms the 24-cycle divider core plus 2 top-level FSM cycles.

### 7.3 How to reproduce in eSim

1. Create a new eSim project and add the seven Verilog files listed in the Appendix as sources.
2. Convert the top-level `dsp_posit16_unit` through NgVeri to produce the 60-pin code model.
3. Create a test schematic, instantiate `dsp_posit16_unit`, and attach virtual clock, reset, start, opcode, and operand ADC bridges as shown in Figure 7.1.
4. Drive operand A to `0x4000` (set `a14 = 1.8 V`, all other A bits 0 V) and operand B to `0x0000` (all B bits 0 V).
5. Set the opcode to `3'b100` (compare) via the opcode bridge.
6. Run the transient simulation and probe `y[15:0]`, `cmp_gt0`, `cmp_eq0`, `cmp_lt0`, `zero_out0`, `nar_out0`, `done0`, `clk0`, and `rst_n0`.
7. Confirm `cmp_gt0` asserts and `cmp_eq0`/`cmp_lt0` remain low, matching the expected `A > B` result.
8. For PWL-driven tests, advance input PWL transitions by 20 ns relative to the clock sampling edge to account for the 1 ns ADC bridge delay and FSM sampling.



## Appendix: File Manifest

| File | Description |
|---|---|
| `dsp_posit16_unit.v` | Top-level POSIT16 ALU (FSM, result mux, flags) |
| `posit16_decode.v` | POSIT16 → sign / scale / 24-bit significand, zero/NaR detect |
| `posit16_encode.v` | sign / scale / 24-bit significand → POSIT16 |
| `posit16_adder.v` | Combinational adder / subtractor |
| `posit16_multiplier.v` | Combinational multiplier |
| `posit16_divider.v` | Sequential restoring divider (22 iterations) |
| `posit16_comparator.v` | Combinational comparator (gt / eq / lt) |
| `dsp_posit16_unit_tb.v` | Original 10-vector testbench |
| `dsp_posit16_unit_stress_tb.v` | 27-vector self-checking stress testbench |
| `docs/esim_posit16_schematic.png` | eSim test schematic capture |
| `docs/esim_posit16_waveform.png` | eSim waveform capture |
| `README.md` | This document |
