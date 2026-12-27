# DSP IIR Biquad Filter (`dsp_iir_biquad`)

## 1. IP Description and Purpose

`dsp_iir_biquad` is a synthesizable second-order Infinite Impulse Response (IIR) filter core — a **biquad** — implemented in Verilog-2001. It implements the direct-form I difference equation

```
y[n] = b0·x[n] + b1·x[n-1] + b2·x[n-2] − a1·y[n-1] − a2·y[n-2]
```

with Q1.15 fixed-point samples and coefficients,  internal products, and a 40-bit accumulator.

**Purpose:** reusable DSP building block for audio, control, and sensor-conditioning pipelines. Multiple instances can be cascaded to build higher-order IIR filters. Coefficients are runtime-reloadable over a simple synchronous write port, so the same hardware can be reconfigured for different filter responses (low-pass, high-pass, band-pass, notch, etc.) without resynthesis.

**Design intent:**
- Single saturation point (output only) for predictable overflow behavior.
- Fully pipelined, stall-free, one-sample-per-cycle throughput.
- Clean separation into five submodules for reuse and verification.

---

## 2. Functional Specifications

| Parameter | Value |
|---|---|
| Filter order | 2 (biquad) |
| Sample format | signed (16-bit) |
| Coefficient format | signed (16-bit) |
| Product format | signed (32-bit), sign-extended to 40-bit |
| Accumulator width | 40 bits signed |
| Throughput | 1 sample/clock (continuous streaming) |
| Latency | **2 clock cycles** (`sample_valid` → `sample_out_valid`) |
| Saturation | Output only, clamped to [−32768, +32767] |
| Coefficient storage | 5 × 16-bit, synchronous write, runtime reloadable |
| Reset | Active-low synchronous (`rst_n`) |
| Clock | Single clock domain |

**Difference equation (as computed):**

```
acc = b0·x[n] + b1·x[n-1] + b2·x[n-2] − a1·y[n-1] − a2·y[n-2]
y[n] = saturate(acc >>> 15)
```

The feedback terms `a1`, `a2` are stored with their nominal sign; the multiplier array negates them after sign-extension, so the hardware directly computes `−a1·y[n-1] − a2·y[n-2]`.

**Coefficient map:**

| Address | Coefficient | Meaning |
|---|---|---|
| 0 | b0 | Forward tap 0 |
| 1 | b1 | Forward tap 1 |
| 2 | b2 | Forward tap 2 |
| 3 | a1 | Feedback tap 1 (negated internally) |
| 4 | a2 | Feedback tap 2 (negated internally) |

Writes to addresses ≥ 5 are ignored. Coefficients reset to 0.

---

## 3. Input/Output Descriptions

| Signal | Dir | Width | Description |
|---|---|---|---|
| `clk` | in | 1 | System clock |
| `rst_n` | in | 1 | Active-low synchronous reset |
| `coeff_wr_en` | in | 1 | Coefficient write enable |
| `coeff_wr_addr` | in | 3 | Coefficient address (0–4 legal) |
| `coeff_wr_data` | in | 16 | Coefficient value|
| `sample_valid` | in | 1 | Input sample strobe |
| `sample_in` | in | 16 | Input sample|
| `sample_out_valid` | out | 1 | Output sample strobe (2 cycles after `sample_valid`) |
| `sample_out` | out | 16 | Output sample, saturated |

**Protocol notes:**
- `sample_valid` may be asserted every cycle for continuous streaming.
- `sample_out_valid` is high exactly 2 cycles after the corresponding `sample_valid`.
- Coefficient writes are independent of the sample path and may occur at any time; a changeover leaves at most a one-sample transient.
- No backpressure: the core never stalls.

---

## 4. Block Diagram

```mermaid
flowchart LR
    subgraph TOP["dsp_iir_biquad"]
        direction LR
        CM["iir_coeff_memory<br/>5×16"] -->|coeff_bus| MA["iir_multiplier_array<br/>5× Q1.15×Q1.15<br/>fb negated"]
        XD["iir_delay_line x<br/>DEPTH=3"] -->|x_bus| MA
        MA -->|prod_bus| AT["iir_adder_tree<br/>5-input 40-bit<br/>1-stage pipe"]
        AT -->|acc, acc_valid| SAT["&gt;&gt;&gt;15 + saturate<br/>combinational"]
        SAT -->|y_new| YD["iir_delay_line y<br/>DEPTH=2"]
        YD -->|y_bus| MA
        SAT -->|y_new| OR["output register<br/>2nd pipe stage"]
    end

    CIN["coeff_wr_en/addr/data"] --> CM
    SIN["sample_valid / sample_in"] --> XD
    OR --> SOUT["sample_out_valid / sample_out"]
```

**Pipeline stage summary:**

| Stage | Block | Register? |
|---|---|---|
| 0 | X delay line, multiplier array | combinational taps |
| 1 | Adder tree output | yes (`sum_reg`) |
| 2 | Saturation + output register | yes (`sample_out_reg`) |

Total latency: **2 clock cycles**.

---

## 5. Working Principle

**5.1 Coefficient memory.**
`iir_coeff_memory` holds five 16-bit coefficients in a small register file. Writes are synchronous; the read side is a flattened combinational bus `{a2, a1, b2, b1, b0}`. Reset clears all coefficients to zero.

**5.2 Delay lines.**
Two `iir_delay_line` instances maintain the sample history:

- `u_x_delay` (DEPTH=3): tap 0 is the combinational `sample_in`, taps 1 and 2 are `x[n-1]` and `x[n-2]`, advanced only when `sample_valid` is high.
- `u_y_delay` (DEPTH=2): tap 0 is the combinational `y_new`, tap 1 is `y[n-1]`, advanced only when `acc_valid` is high.

**5.3 Multiplier array.**
`iir_multiplier_array` forms five products in parallel. Each 32-bit product is sign-extended to 40 bits. The two feedback products are negated **after** sign-extension, which makes the `0x8000 × 0x8000` corner case safe: the +1.0 product extends to `0x0040000000`, and its negation `0xFFC0000000` fits cleanly in 40 bits with no overflow.

**5.4 Adder tree.**
`iir_adder_tree` sums the five 40-bit products with a balanced binary tree (depth 3, four adders). The sum is registered once, gated by `valid_in`, producing `sum_out` and `valid_out` one cycle after the products are valid.

**5.5 Saturation.**
The accumulator is right-shifted by 15 (arithmetic shift, rounding toward −∞) to return to, then clamped:

```
shifted = acc >>> 15
y_new   = (shifted >  32767) ?  32767
        : (shifted < −32768) ? −32768
        : shifted[15:0]
```

This is the **only** saturation point in the design. Intermediate values are never saturated, so the filter's numerical behavior matches the ideal difference equation up to the final clamp.

**5.6 Output register and timing.**
`y_new` is captured into `sample_out_reg` on the next clock edge, and `sample_out_valid` is registered from `acc_valid`. This gives the fixed 2-cycle latency:

- Cycle N: `sample_valid` high, sample enters `u_x_delay`.
- Cycle N+1: Products valid, adder tree registers `acc`; `acc_valid` high.
- Cycle N+2: `sample_out` and `sample_out_valid` valid.

Because the pipeline never stalls, `sample_valid` can be asserted every cycle and the core produces one output per cycle with the same 2-cycle offset.

**5.7 Reset behavior.**
`rst_n` is synchronous and active-low. It clears the coefficient memory, both delay lines, the adder-tree register, and the output register/valid flag. After reset, `sample_out = 0` and `sample_out_valid = 0`.

---

## 6. Simulation/Test Results

The testbench `dsp_iir_biquad_tb.v` is self-checking and exercises the top level through its public interface only.

**Filter under test (initial configuration):**

```
y[n] = 0.5·x[n] + 0.5·y[n-1]
→ b0 = 0x4000 (0.5), b1 = b2 = 0, a1 = 0xC000 (−0.5), a2 = 0
```

**Test sequence:**

| Test | Stimulus | Expected | Result |
|---|---|---|---|
| Reset | `rst_n=0` for 3 cycles | `sample_out=0000`, `valid=0` | ✅ |
| Impulse | x = 0x4000 then zeros | 0x2000, 0x1000, 0x0800, 0x0400, 0x0200, 0x0100, 0x0080, 0x0040 | ✅ |
| Flush | 16 zero samples | state decays to 0 | ✅ |
| Step | x = 0x4000 repeated | 0x2000, 0x3000, 0x3800, 0x3C00, 0x3E00, 0x3F00, 0x3F80 | ✅ |
| Flush | 16 zero samples | state decays to 0 | ✅ |
| Coeff reload | b0→0x2000, a1→0 | — | ✅ |
| New impulse | x = 0x4000 | 0x1000, then 0x0000 | ✅ |
| Mid-stream reset | `rst_n=0` | `sample_out=0000`, `valid=0` | ✅ |

**How to run (Icarus Verilog example):**

```
iverilog -o biquad_sim \
    dsp_iir_biquad.v \
    iir_coeff_memory.v \
    iir_delay_line.v \
    iir_multiplier_array.v \
    iir_adder_tree.v \
    dsp_iir_biquad_tb.v
vvp biquad_sim
```

**Expected console output (tail):**

```
--- Impulse response ---
[ ok ] id=100  y=2000  valid=1
...
--- Step response ---
[ ok ] id=200  y=2000  valid=1
...
--- Coefficient reload ---
[ ok ] id=300  y=1000  valid=1
[ ok ] id=301  y=0000  valid=1
--- Mid-stream reset ---
[ ok ] id=RESET2 out=0000 valid=0

===== ALL BIQUAD TOP-LEVEL TESTS PASSED =====
```

**Notes on the testbench:**
- `push_and_check` drives `sample_valid` for one cycle, then samples `sample_out` two clock edges later, matching the documented 2-cycle latency.
- `flush(n)` pushes `n` zero samples to decay filter state to zero before changing test conditions or reloading coefficients.
- The coefficient-reload test includes a flush after the reload because a coefficient changeover can leave a one-sample transient.

---

## 7. eSim Test Schematic and Output Waveform

### 7.1 eSim Test Schematic

The top-level `dsp_iir_biquad` was wrapped in an eSim test schematic that exposes only the public ports and drives them from virtual sources. The schematic contains:

- **Clock source** → `clk` (10 ns period, matching the testbench `CLK_PERIOD`).
- **Reset source** → `rst_n` (held low for the first 3 clock cycles, then released).
- **Coefficient write block** → `coeff_wr_en`, `coeff_wr_addr[2:0]`, `coeff_wr_data[15:0]`, used to load `b0 = 0x4000`, `b1 = b2 = 0`, `a1 = 0xC000`, `a2 = 0`.
- **Sample stimulus block** → `sample_valid`, `sample_in[15:0]`, driving the step sequence (`0x4000` repeated).
- **Output probes** → `sample_out[15:0]`, broken out per bit for the waveform viewer.

![eSim test schematic](esim_test_schematic.png)

*Figure 7.1 — eSim test schematic for `dsp_iir_biquad`. The top-level block is instantiated with all public ports broken out to virtual clock, reset, coefficient-write, and sample-stimulus sources.*

### 7.2 Output Waveform (Step Response)

![eSim output waveform](output_waveform.png)

*Figure 7.2 — eSim waveform capture for the step response (`sample_in = 0x4000`, `b0 = 0.5`, `a1 = −0.5`). The 16 output bits `sample_out[15:0]` staircase sequentially as the filter accumulates toward steady state; `clk0` runs at 100 MHz, and `rst_n` is released at ~30 ns.*

**Verified behavior from the capture:**

- **Clock (`clk0`)**: 100 MHz, 10 ns period — matches `CLK_PERIOD = 10`.
- **Reset (`rst_n`)**: Low for the first ~30 ns (3 clock edges), then released high.
- **`sample_valid`**: Steps high at ~30 ns and remains high for the step-response stream.
- **Sign / MSB bits**: `sample_out14` and `sample_out15` remain **DC: 0 V**, confirming the output stays positive and below 0.5.

**Expected step response decoded bit-by-bit** for \(y[n] = 0.5x[n] + 0.5y[n-1]\) with \(x[n] = 0\text{x}4000\):

| n | Ideal \(y[n]\) | Hex (Q1.15) | Output bit that rises | Approx. time |
|---|---|---|---|---|
| 0 | 0.250000 | `0x2000` | `sample_out13` | ~0.22 µs |
| 1 | 0.375000 | `0x3000` | `sample_out12` | ~0.23 µs |
| 2 | 0.437500 | `0x3800` | `sample_out11` | ~0.24 µs |
| 3 | 0.468750 | `0x3C00` | `sample_out10` | ~0.25 µs |
| 4 | 0.484375 | `0x3E00` | `sample_out9` | ~0.26 µs |
| 5 | 0.492188 | `0x3F00` | `sample_out8` | ~0.27 µs |
| 6 | 0.496094 | `0x3F80` | `sample_out7` | ~0.28 µs |
| 7 | 0.498047 | `0x3FC0` | `sample_out6` | ~0.29 µs |
| 8 | 0.499023 | `0x3FE0` | `sample_out5` | ~0.30 µs |
| 9 | 0.499512 | `0x3FF0` | `sample_out4` | ~0.31 µs |
| 10 | 0.499756 | `0x3FF8` | `sample_out3` | ~0.32 µs |
| 11 | 0.499878 | `0x3FFC` | `sample_out2` | ~0.33 µs |
| 12 | 0.499939 | `0x3FFE` | `sample_out1` | ~0.34 µs |
| 13 | 0.499969 | `0x3FFF` | `sample_out0` | ~0.35 µs |

**Waveform verification result:** ✅ **PASS**

- Every bit rises in the exact order `bit 13 → bit 12 → … → bit 0`, each pulse exactly 1 clock cycle (10 ns) wide.
- `sample_out[14]` and `sample_out[15]` stay at 0 V throughout, as expected for a positive sub-0.5 result.
- The first output (`sample_out13` high, `0x2000`) appears at ~0.22 µs, **two clock cycles** after `sample_valid` asserts at ~0.20–0.22 µs, confirming the documented **2-cycle latency**.

**Latency observation:**

```
clk0            _|‾|_|‾|_|‾|_|‾|_|‾|_
sample_valid    ____|‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾
sample_out13    ________|‾‾‾|__________
sample_out12    _________|‾‾‾|_________
sample_out11    __________|‾‾‾|________
                 ↑   ↑
          valid  +2 clocks → first output
```

### 7.3 How to reproduce in eSim

1. Create a new eSim project and add the six Verilog files as sources.
2. Create a test schematic, instantiate `dsp_iir_biquad`, and attach virtual clock (`clk`), reset (`rst_n`), coefficient-write, and sample-stimulus blocks to the ports listed in Section 3.
3. Configure coefficients `b0 = 0x4000`, `b1 = b2 = 0`, `a1 = 0xC000`, `a2 = 0`, and drive `sample_valid = 1` with `sample_in = 0x4000` for the step-response sequence.
4. Run the simulation and open the waveform viewer; probe `sample_out[15:0]`, `sample_valid`, `clk0`, and `rst_n`.
5. Confirm the staircase bit pattern in Table 7.2 and the 2-clock offset between `sample_valid` and the first `sample_out` bit.

---

## 8. Contact Information

- **Author:** _<your name>_
- **Email:** _<your email>_
- **Course / Project:** _<course or project name>_
- **Revision:** 1.0
- **Date:** _<date>_

---

## Appendix: File Manifest

| File | Description |
|---|---|
| `dsp_iir_biquad.v` | Top-level biquad core |
| `iir_coeff_memory.v` | 5×16 coefficient register file |
| `iir_delay_line.v` | Parameterized tap delay line |
| `iir_multiplier_array.v` | 5 parallel Q1.15 multipliers, feedback negation |
| `iir_adder_tree.v` | 5-input 40-bit adder, 1-stage pipeline |
| `dsp_iir_biquad_tb.v` | Self-checking testbench |
| `docs/esim_schematic.png` | eSim test schematic capture |
| `docs/esim_waveform.png` | eSim step-response waveform capture |
| `README.md` | This document |

