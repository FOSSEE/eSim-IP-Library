# RPN Stack Calculator - Digital IP Specification

**Module:** `rpn_stack_calc`  
**Type:** Compute IP (Reverse Polish Notation stack machine)  
**Language:** Verilog-2001 (synthesizable, no SystemVerilog)  
**Version:** 1.0

## 1. Overview
A small stack machine. Operands are pushed onto a stack; operators act on the
top two entries and replace them with the result. Example: `(3 + 4) * 5` is
`PUSH 3, PUSH 4, ADD, PUSH 5, MUL`, leaving 35 on top of the stack.

One operation executes per clock edge while `start` is high.

## 2. Parameters
| Parameter | Default | Description |
|---|---|---|
| `WIDTH` | 16 | Data width in bits (signed two's complement) |
| `DEPTH` | 8 | Number of stack entries |
| `AW` | 3 | Must equal log2(DEPTH). `count` is `AW+1` bits wide |

## 3. Ports
| Port | Dir | Width | Description |
|---|---|---|---|
| `clk` | in | 1 | Clock, rising edge |
| `rst` | in | 1 | Synchronous reset, active-high |
| `start` | in | 1 | Execute `op` on this clock edge |
| `op` | in | 4 | Operation code (section 4) |
| `data_in` | in | WIDTH | Value for `PUSH` (signed) |
| `tos` | out | WIDTH | Top of stack (0 if empty) |
| `nos` | out | WIDTH | Next on stack (0 if fewer than 2 entries) |
| `count` | out | AW+1 | Number of entries currently on the stack |
| `done` | out | 1 | Pulses for 1 cycle after a successful operation |
| `err_overflow` | out | 1 | Pulses for 1 cycle: PUSH/DUP on a full stack |
| `err_underflow` | out | 1 | Pulses for 1 cycle: not enough operands |
| `err_arith` | out | 1 | Pulses for 1 cycle: result did not fit in WIDTH bits |

## 4. Operation codes
| `op` | Name | Operands needed | Effect |
|---|---|---|---|
| 0 | NOP | 0 | No change |
| 1 | PUSH | 0 | Push `data_in` |
| 2 | ADD | 2 | `nos + tos`, replaces both |
| 3 | SUB | 2 | `nos - tos`, replaces both (`a b -` gives a-b) |
| 4 | MUL | 2 | `nos * tos`, lower WIDTH bits kept |
| 5 | DUP | 1 | Duplicate top entry |
| 6 | SWAP | 2 | Exchange top two entries |
| 7 | DROP | 1 | Remove top entry |
| 8 | CLEAR | 0 | Empty the stack |
| 9-15 | reserved | - | Treated as NOP |

## 5. Timing
- All inputs are sampled on the rising edge of `clk`.
- The operation runs only on edges where `start = 1`.
- `tos`, `nos` and `count` update after that edge and are valid for the next cycle.
- `done` and the three error flags are registered, and are high for exactly one
  cycle after the edge on which the operation ran.
- `rst` clears `count` and all flags. Stack contents are not cleared, but they
  are unreachable while `count = 0`.

## 6. Error behaviour
| Condition | Flag | Stack change |
|---|---|---|
| PUSH or DUP when `count = DEPTH` | `err_overflow` | None |
| ADD/SUB/MUL/SWAP with `count < 2`, or DUP/DROP with `count = 0` | `err_underflow` | None |
| ADD/SUB/MUL result outside the signed WIDTH range | `err_arith` | Operation completes, truncated result stored, `done` also pulses |

## 7. Verification
| Testbench | What it checks |
|---|---|
| `tb_rpn_stack_calc.v` | Directed: `(3+4)*5`, SUB, SWAP, DUP, DROP, CLEAR, underflow, overflow, arithmetic overflow |
| `tb_rpn_random.v` | 5000 random operations compared with a behavioural reference model (count and top of stack after every operation) |

Both print a PASS/FAIL summary and finish with `$finish`.

## 8. Synthesis notes
- Fully synchronous, single clock, no latches expected.
- The stack is a register array with a combinational read, so it maps to
  flip-flops (not block RAM).
- The multiplier is combinational. For a high-speed ASIC clock, register the
  multiplier output (pipeline) and add a 1-cycle wait to `done`.
- Run `yosys -s synth.ys` and record the cell count and warnings here:

| Item | Result |
|---|---|
| Cell count | (fill in after synthesis) |
| Warnings | (fill in after synthesis) |
| Max frequency | (fill in after synthesis) |

## 9. Known limitations
- No DIV operation.
- Only signed arithmetic.
- No bus wrapper (Wishbone/APB); the interface is direct signals.
