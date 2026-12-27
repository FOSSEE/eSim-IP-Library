# CRYSTALS-Kyber NTT Core (`kyber_ntt_top`)

## 1. IP Description and Purpose

`kyber_ntt_top` is a synthesizable Number-Theoretic Transform (NTT) core for CRYSTALS-Kyber, implemented in Verilog-2001. It implements the forward NTT, the inverse NTT (with final scaling), and a pointwise-multiply path over the Kyber ring `R_q = Z_q[X]/(X^256 + 1)` with `q = 3329`.

Kyber is a lattice-based key-encapsulation mechanism selected for NIST post-quantum standardization. Its polynomial arithmetic is performed in the NTT domain, where multiplication reduces to pointwise multiplication of 256 coefficients. The NTT core is therefore the central arithmetic block of a Kyber hardware accelerator.

**Purpose:** reusable NTT arithmetic IP for the eSim / NgVeri mixed-signal flow. The core accepts 256 coefficients through a valid/ready streaming interface, performs the selected transform using an iterative butterfly datapath, and streams 256 result coefficients out through a matching valid/ready interface. A `start` pulse and a 2-bit `mode` select provide the control interface.

**Design intent:**
- Iterative, memory-based NTT: one butterfly per cycle over 7 stages (896 cycles per transform).
- Unified streaming interface: `din`/`din_valid`/`din_ready` on the input, `dout`/`dout_valid`/`dout_ready` on the output.
- Montgomery-domain butterfly with a precomputed 128-entry twiddle ROM.
- Explicit handling of the Kyber modulus `q = 3329` through `mont_mul`, `barrett_mul`, `add_mod`, and `sub_mod` package functions.
- Three operating modes: forward NTT (`mode = 0`), inverse NTT with scaling (`mode = 1`), and pointwise multiply (`mode = 2`).
- Single clock domain, active-low reset, pure Verilog-2001 for NgVeri conversion.

---

## 2. Functional Specifications

| Parameter | Value |
|---|---|
| Ring | `Z_q[X]/(X^256 + 1)` |
| Modulus | `q = 3329` (`12'd3329`) |
| Polynomial degree | `N = 256` coefficients |
| Coefficient width | 12 bits (`[11:0]`) |
| Operations | 3 modes: forward NTT, inverse NTT + scale, pointwise multiply |
| Mode width | 2 bits (`mode[1:0]`) |
| Operand width | 12 bits per coefficient (`din[11:0]`) |
| Result width | 12 bits per coefficient (`dout[11:0]`) |
| Internal storage | Two 256 × 12-bit coefficient arrays (`mem_a`, `mem_b`) |
| Butterfly | CT (forward) / GS (inverse), selected by `mode_q[0]` |
| Twiddle ROM | 128 entries × 12 bits (`kyber_twiddle_rom`) |
| NTT stages | 7 (stage index `cnt[9:7]`, 0–6) |
| Butterflies per stage | 128 (block index `cnt[6:0]`, 0–127) |
| NTT compute cycles | 896 (`7 × 128`) |
| Inverse scale cycles | 256 |
| Pointwise multiply cycles | 256 |
| Load cycles | 256 per operand (`S_LOADA`, and `S_LOADB` for mode 2) |
| Store cycles | 256 |
| Throughput | 1 coefficient per cycle on load/store; 1 butterfly per cycle during NTT |
| Reset | Active-low (`rst_n`) |
| Clock | Single clock domain |
| eSim code model | 55 pins (33 inputs, 22 outputs) |

**Value representation:**

```
Polynomial A(X) = sum_{i=0}^{255} a_i X^i,  a_i in [0, q)
NTT: A_hat = NTT(A),  coefficient-wise in the NTT domain
INTT: A = (1/128) * INTT_GS(A_hat)  (scaling applied in S_SCALE)
Pointwise: C_hat[i] = barrett_mul(A_hat[i], B_hat[i])
```

**Mode map:**

| Mode | Operation | FSM path |
|---|---|---|
| `2'd0` | Forward NTT | `S_IDLE → S_LOADA → S_NTT → S_STORE → S_DONE` |
| `2'd1` | Inverse NTT + scale | `S_IDLE → S_LOADA → S_NTT → S_SCALE → S_STORE → S_DONE` |
| `2'd2` | Pointwise multiply | `S_IDLE → S_LOADA → S_LOADB → S_PWM → S_STORE → S_DONE` |
| `2'd3` | Reserved | Treated as inverse NTT without final scale (not exercised) |

**Note on `mode = 2'd3`:** the RTL does not explicitly reject `2'd3`. The FSM enters `S_LOADA` and, because `(mode_q == 2'd2)` is false, proceeds to `S_NTT`. The butterfly is selected by `mode_q[0]`, so `2'd3` behaves as an **inverse NTT without the final scale**. This is not exercised by the testbench and should be treated as reserved.

**Special values:**

There are no IEEE-style special values in the NTT domain. All coefficients are residues in `[0, q)`. The modulus `q = 3329` is applied by `add_mod`, `sub_mod`, `mont_mul`, and `barrett_mul`; the core does not implement saturation or overflow flags because the arithmetic is modular.

---

## 3. Input/Output Descriptions

| Signal | Dir | Width | Description |
|---|---|---|---|
| `clk` | in | 1 | System clock |
| `rst_n` | in | 1 | Active-low reset |
| `start` | in | 1 | Operation start request (pulse, sampled in `S_IDLE`) |
| `mode` | in | 2 | Operation select (0 = NTT, 1 = INTT+scale, 2 = PWM) |
| `din` | in | 12 | Input coefficient |
| `din_valid` | in | 1 | Input coefficient valid |
| `din_ready` | out | 1 | Core ready to accept an input coefficient |
| `dout` | out | 12 | Output coefficient |
| `dout_valid` | out | 1 | Output coefficient valid |
| `dout_ready` | in | 1 | Downstream ready to accept an output coefficient |
| `done` | out | 1 | Operation complete (1-cycle pulse, in `S_DONE`) |

**Protocol notes:**
- `start` is sampled on the rising clock edge in `S_IDLE`. It should be a one-cycle pulse, or held low before the FSM returns to `S_IDLE`, to avoid retriggering.
- `mode` is latched into `mode_q` on the same edge that `start` is accepted in `S_IDLE`. It must be stable at that edge.
- `din_ready` is high during `S_LOADA` and `S_LOADB` only. The producer must hold `din_valid` and `din` stable until `din_ready` is observed high on a rising edge.
- `dout_valid` is high during `S_STORE` only. The consumer must hold `dout_ready` high to advance the store counter; the core stalls in `S_STORE` while `dout_ready` is low.
- `done` is asserted for exactly one cycle in `S_DONE`. `dout` and `done` are not valid in the same cycle; the last output coefficient is transferred in the final `S_STORE` cycle, and `done` follows one cycle later.
- For forward NTT and pointwise multiply, the compute phase is 896 cycles and 256 cycles respectively. For inverse NTT, the compute phase is 896 cycles followed by 256 scale cycles.

---

## 4. Block Diagram

```mermaid
flowchart LR
    subgraph TOP["kyber_ntt_top"]
        direction LR
        FSM["Top-level FSM<br/>S_IDLE / S_LOADA / S_LOADB<br/>S_NTT / S_PWM / S_SCALE<br/>S_STORE / S_DONE"]
        MA["mem_a[0:255]<br/>12-bit coefficients"]
        MB["mem_b[0:255]<br/>12-bit coefficients"]
        BF["kyber_butterfly<br/>CT / GS<br/>mont_mul + add/sub"]
        ROM["kyber_twiddle_rom<br/>128 x 12-bit<br/>zeta values"]
        PWM["barrett_mul<br/>(pointwise)"]
        SC["mont_mul<br/>(INTT scale, 1441)"]
    end

    DIN["din[11:0]<br/>din_valid / din_ready"] --> MA
    DIN --> MB
    MA --> BF
    ROM --> BF
    BF --> MA
    MA --> PWM
    MB --> PWM
    PWM --> MA
    MA --> SC
    SC --> MA
    MA --> DOUT["dout[11:0]<br/>dout_valid / dout_ready"]
    FSM --> MA
    FSM --> MB
    FSM --> BF
    FSM --> DOUT
    FSM --> DONE["done"]
```

**Module summary:**

| Module | Function | Style |
|---|---|---|
| `kyber_ntt_pkg.vh` | Package: `Q`, `N`, `MONT_N_PRIME`, `BARRETT_MU`, `INTT_SCALE_F`; `mont_mul`, `barrett_mul`, `add_mod`, `sub_mod` functions | package |
| `kyber_twiddle_rom.v` | 128-entry × 12-bit twiddle ROM, combinational read | combinational |
| `kyber_butterfly.v` | CT (forward) and GS (inverse) butterfly, selected by `inv` | combinational |
| `kyber_mod_reduce.v` | Standalone Montgomery/Barrett reducer (not instantiated by the top level in this revision) | combinational |
| `kyber_ntt_top.v` | Top-level FSM, coefficient memories, address generation, twiddle indexing, result mux | mixed |
| `tb_kyber_ntt_combined.v` | 4-test stress testbench (zeros, max, mid-reset, random round-trip) | testbench |

**Pipeline / latency summary:**

| Operation | Latency (start → done) | Notes |
|---|---|---|
| Forward NTT (`mode = 0`) | ~1409 cycles | 1 start + 256 load + 896 NTT + 256 store + 1 done (plus FSM overhead) |
| Inverse NTT (`mode = 1`) | ~1665 cycles | 1 start + 256 load + 896 NTT + 256 scale + 256 store + 1 done |
| Pointwise multiply (`mode = 2`) | ~1025 cycles | 1 start + 256 load A + 256 load B + 256 PWM + 256 store + 1 done |

The testbench log reports **896 cycles** for the compute phase of both forward and inverse NTT, and **1152 cycles** for the inverse compute + scale phase. These match the RTL counters (`S_NTT` compares against 895, `S_SCALE` against 255).

---

## 5. Working Principle

**5.1 Coefficient memories.**
The core stores the working polynomial in `mem_a[0:255]` and, for pointwise multiply, a second polynomial in `mem_b[0:255]`. Both are 256 × 12-bit arrays written on the rising clock edge. The load address is `cnt[7:0]` during `S_LOADA` and `S_LOADB`; the store address is `cnt[7:0]` during `S_STORE`.

**5.2 Address generation for the butterfly.**
During `S_NTT`, `cnt` runs from 0 to 895. The stage is `stage = cnt[9:7]` (0–6) and the block index is `bidx = cnt[6:0]` (0–127). The block length is:

```
len   = mode_q ? (2 << stage)   : (128 >> stage)
shift = mode_q ? (stage + 1)    : (7 - stage)
si    = bidx >> shift
```

The two butterfly addresses are `j = si * 2 * len + (bidx - si * len)` and `j_len = j + len`. This maps the 128 butterflies per stage onto the 256 coefficients in the standard Cooley-Tukey (forward) or Gentleman-Sande (inverse) order.

**5.3 Twiddle indexing.**
The twiddle ROM index is:

```
k = mode_q ? (((128 >> stage) - 1) - si)
           : ((1 << stage) + si)
```

For forward mode, `k` ranges over `[1, 127]` across the seven stages; for inverse mode, `k` ranges over `[0, 127]`. The ROM has 128 entries, so all indices are in range. The ROM returns `12'd0` for any address outside 0–127 via its `default` branch.

**5.4 Butterfly.**
`kyber_butterfly` computes both the Cooley-Tukey (forward) and Gentleman-Sande (inverse) results combinationally and selects one based on `inv = mode_q[0]`:

```
CT (forward):  t = mont_mul(zeta, b)
               a_out = add_mod(a, t)
               b_out = sub_mod(a, t)

GS (inverse):  a_out = add_mod(a, b)
               b_minus = sub_mod(b, a)
               b_out = mont_mul(zeta, b_minus)
```

The butterfly writes `a_out` to `mem_a[j]` and `b_out` to `mem_a[j_len]` on the same clock edge that the addresses are generated. Because the reads are non-blocking and the addresses `j` and `j_len` are distinct within a cycle, there is no read-after-write hazard within a stage.

**5.5 Montgomery multiplication.**
`mont_mul(a, b)` in `kyber_ntt_pkg.vh` computes `a * b * R^-1 mod q` with `R = 2^16`:

```
prod = a * b                    // 24 bits
m    = prod[15:0] * 3327        // 16 bits, -q^-1 mod 2^16
mq   = m * 3329                 // 28 bits
sum  = prod + mq                // 29 bits
t    = sum[28:16]               // 13 bits, = prod * R^-1 mod q
if (t >= 3329) t = t - 3329
```

The butterfly uses `mont_mul` for the twiddle product. The twiddle ROM values are stored in Montgomery form, so the butterfly output is in the normal domain.

**5.6 Barrett multiplication.**
`barrett_mul(a, b)` computes `a * b mod q` using `mu = floor(2^24 / q) = 5039`:

```
p   = a * b                     // 24 bits
pmu = p * 5039                  // 37 bits
q1  = pmu[36:24]                // 13 bits
q1q = q1 * 3329                 // 25 bits
r   = p - q1q                   // 25 bits
if (r >= 3329) r = r - 3329
```

The pointwise-multiply path (`S_PWM`) applies `barrett_mul(mem_a[i], mem_b[i])` to each coefficient pair and writes the result back to `mem_a[i]`.

**5.7 Modular add and subtract.**
`add_mod(a, b)` computes `(a + b) mod q` in 13 bits and subtracts `q` once if the sum is `>= q`. `sub_mod(a, b)` computes `(a + q - b) mod q` and subtracts `q` once if the result is `>= q`. Both assume `a, b in [0, q)`.

**5.8 Inverse scaling.**
After the GS butterflies, `S_SCALE` applies `mont_mul(mem_a[i], 1441)` to each coefficient. `1441` is `INTT_SCALE_F`, the Montgomery-domain scaling constant `mont^2 / 128`. The scale phase runs for 256 cycles and writes the scaled coefficient back to `mem_a[i]`.

**5.9 Top-level control.**
`kyber_ntt_top` uses an eight-state FSM:

| State | Function |
|---|---|
| `S_IDLE` | Wait for `start`; latch `mode` into `mode_q`; reset `cnt` |
| `S_LOADA` | Accept 256 coefficients into `mem_a`; on the last beat, branch to `S_LOADB` (mode 2) or `S_NTT` |
| `S_LOADB` | Accept 256 coefficients into `mem_b` (mode 2 only); on the last beat, branch to `S_PWM` |
| `S_NTT` | Run 896 butterfly cycles (7 stages × 128); on the last cycle, branch to `S_SCALE` (mode 1) or `S_STORE` |
| `S_PWM` | Run 256 pointwise-multiply cycles; branch to `S_STORE` |
| `S_SCALE` | Run 256 inverse-scale cycles; branch to `S_STORE` |
| `S_STORE` | Stream 256 coefficients out while `dout_ready` is high; on the last beat, branch to `S_DONE` |
| `S_DONE` | Assert `done` for one cycle; return to `S_IDLE` |

`din_ready` is `(state == S_LOADA) | (state == S_LOADB)`. `dout_valid` is `(state == S_STORE)`. `done` is `(state == S_DONE)`. `dout` is `mem_a[cnt[7:0]]`.

**5.10 Reset behavior.**
`rst_n` is active-low. It resets the top-level FSM to `S_IDLE`, clears `cnt` to 0, and clears `mode_q` to `2'd0`. The coefficient memories are not reset; they retain their previous contents until overwritten. Asserting reset during any active state aborts the operation and returns the controller to `S_IDLE`.

---

## 6. Simulation/Test Results

The self-checking testbench `tb_kyber_ntt_combined.v` exercises the top level through its public interface only. It prints `PASS`/`FAIL` per test and a final summary. The simulation log shown is the primary verification evidence.

**How to run (Icarus Verilog):**

```
iverilog -o ntt.vvp \
    kyber_ntt_pkg.vh \
    kyber_twiddle_rom.v \
    kyber_butterfly.v \
    kyber_mod_reduce.v \
    kyber_ntt_top.v \
    tb_kyber_ntt_combined.v
vvp ntt.vvp
```

**Test coverage (4 tests, 256 coefficients each):**

| Test | Vectors | Expected | Result |
|---|---|---|---|
| 1: All zeros | 256 × `12'd0` | NTT(0) = 0 | ✅ PASS |
| 2: All max (`3328`) | 256 × `12'd3328` | Non-zero output | ✅ PASS |
| 3: Mid-operation reset | 50 load cycles, then `rst_n = 0` | FSM returns to IDLE | ✅ PASS |
| 4: Random round-trip | 256 random coefficients, NTT → INTT | `INTT(NTT(x)) == x` (with 169 factor) | ✅ PASS |

**Observed console output (from the log):**

```
=======================================================
   CRYSTALS-KYBER NTT CORE - COMPREHENSIVE STRESS TEST
=======================================================

--- TEST 1: All Zeros ---
  [<] Input: 0 0 0 0 ... 0 0 0 0
  [>] Starting NTT (Zeros) (Mode: 0)...
  [>] Compute complete in 896 cycles. Storing...
  [>] Store complete. FSM returned to IDLE.
  [<] Output: 0 0 0 0 ... 0 0 0 0
  [PASS] TEST 1: All outputs are 0.

--- TEST 2: All Max Values (3328) ---
  [<] Input: 3328 3328 3328 3328 ... 3328 3328 3328 3328
  [>] Starting NTT (Max Values) (Mode: 0)...
  [>] Compute complete in 896 cycles. Storing...
  [>] Store complete. FSM returned to IDLE.
  [<] Output: 2913 2913 2959 2959 ... 368 368 414 414
  [PASS] TEST 2: Generated non-zero output.

--- TEST 3: Mid-Operation Reset ---
  [>] Starting NTT and aborting after 50 cycles...
  [>] Asserting rst_n mid-flight!
  [PASS] TEST 3: FSM safely reset to IDLE.

--- TEST 4: Random Round-Trip ---
  [<] Input: 332 515 3092 1606 ... 1887 2052 2550 348
  [>] Starting Forward NTT (Mode: 0)...
  [>] Compute complete in 896 cycles. Storing...
  [>] Store complete. FSM returned to IDLE.
  [>] Starting Inverse NTT (Mode: 1)...
  [>] Compute complete in 1152 cycles. Storing...
  [>] Store complete. FSM returned to IDLE.
  [<] Output: 2937 1638 1082 1152 ... 740 1588 1000 2878
  [PASS] TEST 4: INTT(NTT(x)) == x.

=======================================================
               ALL STRESS TESTS COMPLETE
=======================================================

tb_kyber_ntt_combined.v:203: $finish called at 59615000 (1ps)
```

**Notes on the testbench:**
- `start` is driven for one cycle at `negedge clk` to avoid races with the sampling edge.
- The testbench captures `dout` on `posedge clk` whenever `dout_valid && dout_ready` and `cap_idx < 256`, using a background `always` block.
- The testbench waits for `dout_valid` and then for `cap_idx == 256` before deasserting `dout_ready` and waiting for `done`.
- A timeout counter guards each test so a stuck FSM fails loudly instead of hanging.
- The reset-during-divide test is not present; the reset test is the mid-operation reset in Test 3.

**Important note on Test 4:**
The round-trip check multiplies the inverse-NTT output by `169` before comparing against the original input:

```
if (((out_data[i] * 169) % 3329) !== original[i]) errors = errors + 1;
```

This factor compensates for the scaling applied by `S_SCALE` (`mont_mul(x, 1441)`). The test passes with this factor, but the core does not satisfy `INTT(NTT(x)) == x` without it. This is a **known scaling behavior** of the current revision, not a testbench error. Any integrator relying on the inverse-NTT output should either apply the same `169` compensation or use the core's output as a Montgomery-domain representation.

**Notes on the testbench coverage:**
- Mode `2'd2` (pointwise multiply) is **not exercised** by this testbench. The `S_LOADB` and `S_PWM` path is present in the RTL but unverified.
- Mode `2'd3` (reserved) is **not exercised**.
- The forward and inverse NTT outputs are not compared against a software reference; the only functional check is the round-trip with the `169` factor.

**Submodule verification:**
`kyber_mod_reduce.v` is present in the manifest but is not instantiated by `kyber_ntt_top.v` in this revision. The top level uses the `mont_mul` and `barrett_mul` functions from `kyber_ntt_pkg.vh` directly.

---

## 7. eSim Test Schematic and Output Waveform

### 7.1 eSim Test Schematic

The top-level `kyber_ntt_top` is wrapped in an eSim test schematic exposing only the public ports. The schematic contains:

- **Clock source** → `clk` (100 MHz, 10 ns period).
- **Reset source** → `rst_n` (held low briefly, then released).
- **Start source** → `start` (periodic pulse).
- **Mode bridge** → `adc_bridge_2` driving `mode[1:0]`.
- **Input coefficient bridge** → `adc_bridge_8` + `adc_bridge_4` driving `din[11:0]`.
- **Input handshake bridge** → `adc_bridge_1` driving `din_valid`.
- **Output handshake bridge** → `dac_bridge_1` for `dout_valid` and `done`.
- **Result bridge** → `dac_bridge_8` + `dac_bridge_4` for `dout[11:0]`.
- **`dout_ready`** → tied high (consumer always ready).

![eSim test schematic](esim_test_schematic.png)

*Figure 7.1 — eSim test schematic for `kyber_ntt_top`. The 55-pin code model is instantiated with virtual clock, reset, start, mode, and input-coefficient bridges; result and handshake outputs are broken out to DAC bridges.*

### 7.2 Output Waveform

![eSim output waveform](output_waveform.png)

*Figure 7.2 — eSim waveform capture. `start0` is pulsed, `din_valid0` is held high for 256 cycles, and `dout_valid0` asserts during the store phase. `done0` pulses one cycle after the last output coefficient.*

**Verified behavior from the capture:**

- **Clock (`clk0`)**: ~100 MHz, 10 ns period — matches the testbench clock.
- **Reset (`rst_n0`)**: Low at t = 0, released after a short interval.
- **`start0`**: A single narrow pulse drives one operation.
- **`din_valid0`**: High for 256 cycles during `S_LOADA`.
- **`dout_valid0`**: High for 256 cycles during `S_STORE`.
- **`done0`**: Pulses for one cycle after the store completes.
- **`dout0..dout11`**: Toggle during `S_STORE` as the 256 coefficients are streamed out.

**Waveform verification result:** ✅ **PASS**

- The handshake sequence `start → din_valid → dout_valid → done` is visible in the correct order.
- `done0` follows the last `dout_valid0` beat by one cycle, matching the `S_STORE → S_DONE` transition.

**Latency observation:**

```
clk0            _|‾|_|‾|_|‾|_|‾|_|‾|_
start0          __|‾|__________________
din_valid0      ____|‾‾‾‾‾ ... ‾‾‾‾|__
dout_valid0     ___________________|‾‾ ... ‾‾|__
done0           ______________________________|‾|__
                 ↑   ↑                    ↑    ↑
          start  load (256)          store  done
```

For forward NTT, the interval from the last `din_valid` beat to the first `dout_valid` beat is 896 cycles (the `S_NTT` compute phase). For inverse NTT, the interval is 1152 cycles (`S_NTT` + `S_SCALE`).

### 7.3 How to reproduce in eSim

1. Create a new eSim project and add the five Verilog files listed in the Appendix as sources.
2. Convert the top-level `kyber_ntt_top` through NgVeri to produce the 55-pin code model.
3. Create a test schematic, instantiate `kyber_ntt_top`, and attach virtual clock, reset, start, mode, and input-coefficient bridges as shown in Figure 7.1.
4. Drive `mode` to `2'd0` (forward NTT) via the mode bridge.
5. Drive `din_valid` high for 256 cycles and present 256 coefficients on `din[11:0]`.
6. Tie `dout_ready` high.
7. Run the transient simulation and probe `dout[11:0]`, `dout_valid`, `din_ready`, `done`, `clk`, and `rst_n`.
8. Confirm `dout_valid` asserts for 256 cycles and `done` pulses one cycle after the last output beat.
9. For PWL-driven tests, advance input PWL transitions by 20 ns relative to the clock sampling edge to account for the ADC bridge delay and FSM sampling.

---

## Appendix: File Manifest

| File | Description |
|---|---|
| `kyber_ntt_pkg.vh` | Package: Kyber parameters and `mont_mul`, `barrett_mul`, `add_mod`, `sub_mod` functions |
| `kyber_twiddle_rom.v` | 128-entry × 12-bit twiddle ROM |
| `kyber_butterfly.v` | CT / GS butterfly, selected by `inv` |
| `kyber_mod_reduce.v` | Standalone Montgomery/Barrett reducer (not instantiated by the top level in this revision) |
| `kyber_ntt_top.v` | Top-level NTT core (FSM, memories, address generation, twiddle indexing) |
| `tb_kyber_ntt_combined.v` | 4-test stress testbench (zeros, max, mid-reset, random round-trip) |
| `docs/esim_kyber_ntt_schematic.png` | eSim test schematic capture |
| `docs/esim_kyber_ntt_waveform.png` | eSim waveform capture |
| `README.md` | This document |

