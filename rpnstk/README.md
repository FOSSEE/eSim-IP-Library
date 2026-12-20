# RPN Stack Calculator (rpnstk)

## Description
RPN stands for Reverse Polish Notation, where the numbers come first and the operator comes after. For example, `3 + 4` is written as: push 3, push 4, ADD. RPN needs no brackets and maps naturally onto a hardware stack.

This IP is a stack-based calculator written in Verilog for the eSim NgVeri flow.

- 8-entry stack, 16-bit data (fixed sizes, no parameters, so the NgVeri parser can read the port list)
- 4-bit op code selects the operation
- Outputs: top of stack (`tos`), next of stack (`nos`), stack `count`, a `done` pulse and three error flags
- `SUB` computes next-on-stack minus top-of-stack (`nos - tos`)
- Errors: pushing onto a full stack sets `err_overflow`; operating on too few entries sets `err_underflow`; a signed result that does not fit in 16 bits sets `err_arith`

## Operations

| op | Name | Action |
|----|------|--------|
| 0 | NOP | No operation |
| 1 | PUSH | Push `data_in` onto the stack |
| 2 | ADD | Pop two, push `nos + tos` |
| 3 | SUB | Pop two, push `nos - tos` |
| 4 | MUL | Pop two, push `nos * tos` |
| 5 | DUP | Duplicate the top of stack |
| 6 | SWAP | Swap the top two entries |
| 7 | DROP | Remove the top of stack |
| 8 | CLEAR | Empty the stack |

One operation runs for each `start` pulse.

## Block Diagram

![Block diagram](block_diagram_rpn.png)

## Ports

| Direction | Port | Description |
|-----------|------|-------------|
| Input | `clk` | Clock |
| Input | `rst` | Reset |
| Input | `start` | Starts one operation |
| Input | `op[3:0]` | Operation code |
| Input | `data_in[15:0]` | Value to push |
| Output | `tos[15:0]` | Top of stack |
| Output | `nos[15:0]` | Next entry on the stack |
| Output | `count[3:0]` | Number of values on the stack |
| Output | `done` | Pulses when an operation finishes |
| Output | `err_overflow` | Push or DUP on a full stack |
| Output | `err_underflow` | Not enough entries for the operation |
| Output | `err_arith` | Signed result does not fit in 16 bits |

## Folder Structure

```
rpnstk/
├── README.md
├── block_diagram_rpn.png
├── block_diagram_rpn.pdf
├── simulation_rpn.png
├── esim_project/      eSim test circuit project files
└── verilog/           Verilog design and testbenches
```

## Verilog Files

| File | Purpose |
|------|---------|
| `rpn_stack_calc.v` | RPN calculator (NgVeri version, 16-bit, 8 entries) |
| `tb_rpn_stack_calc.v` | Directed self-checking testbench: PUSH, ADD, MUL, SUB, SWAP, DUP, DROP, CLEAR, and the underflow, overflow and arithmetic error flags |
| `tb_rpn_random.v` | Randomised testbench: 5000 random operations compared with a reference model (uses the parameterised version of the calculator) |

## How to Run in eSim
1. Open the project in `esim_project/` with eSim.
2. Open the schematic. ADC bridges drive the inputs and DAC bridges bring the outputs back to the plots.
3. Run the transient simulation.

## Simulation Result
The test repeats PUSH (`op = 0001`) with `data_in = 5`. A `start` pulse is applied every 20 µs from 35 µs, so each pulse pushes one value.

- `count` rises to 1, 2 and 3 at 40, 60 and 80 µs
- `done` pulses for one clock on every push
- `tos` = 5 from 40 µs, and `nos` = 5 from 60 µs
- All error flags stay 0

![Simulation](simulation_rpn.png)

PUSH is verified in eSim. The directed testbench checks the other operations in Verilog simulation.

**Next test:** run to 250 µs to check overflow, push a larger value, and test ADD, SUB, MUL, DUP, SWAP and DROP in eSim.

## Author
Shaik Yasmin, RGUKT Nuzvid
eSim Digital IP Design Internship 2026, FOSSEE, IIT Bombay
Mentor: Ms. Shanthi Priya K
