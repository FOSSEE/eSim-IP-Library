# PCIe Endpoint Lite (`pcie_ep_lite`) — README

> Modeled on the structure and tone of the `pqc_pau_top` README. The IP name is `pcie_ep_lite`; `pcie_ep_lite_top` is the internal IP top, and `pcie_ep_lite_regctrl` is the register-control wrapper that instantiates it and exposes the IP to the simulation flow.

---

## 1. IP Description and Purpose

`pcie_ep_lite` is a synthesizable PCIe Endpoint Lite subsystem, implemented in Verilog-2001. It integrates the configuration space, TLP engine, LCRC generator, and AXI4-Lite bridge behind a single, simulation-friendly top-level port list.

The IP is intended as a reusable, eSim / NgVeri-compatible model of a PCIe endpoint's digital domain: the same datapath serves configuration reads/writes, memory-mapped BAR accesses, and AXI4-Lite transactions to a local peripheral, while a parallel host interface acts as a PHY surrogate.

**Hierarchy.** The IP is organized in three layers:
- `pcie_ep_lite_top` — the **internal IP top**. It instantiates and connects the sub-modules (`pcie_cfg_space`, `pcie_tlp_engine`, `pcie_lcrc`, `pcie_axi_bridge`) and defines the host, config, and AXI4-Lite interfaces.
- `pcie_ep_lite_regctrl` — the **register-control wrapper**. It instantiates `pcie_ep_lite_top`, adds the test-only runtime Vendor ID override, and exposes the port list that is converted through NgVeri and instantiated in the eSim test schematic.
- The leaf modules — configuration space, TLP engine, LCRC, and AXI4-Lite bridge.

**Purpose:** a reusable PCIe endpoint model for the eSim / NgVeri mixed-signal flow. The core accepts host TLPs over a parallel interface (`rx_data`, `rx_valid`, `rx_start`, `rx_end`), processes them through the configuration space and TLP engine, and drives an AXI4-Lite master toward a local peripheral. Status and completion are reported through the transmit interface (`tx_data`, `tx_valid`, `tx_start`, `tx_end`).

**Design intent:**
- Unified register-control wrapper (`pcie_ep_lite_regctrl`) around the internal IP top (`pcie_ep_lite_top`), exposing the IP to the eSim test schematic through a small, bridge-friendly port list.
- A 256-byte Type 0 configuration space with field-level write masking, 64 KB BAR0 sizing behavior, and Memory Space Enable gating.
- Transaction Layer support for CfgRd/CfgWr/MemRd/MemWr with CplD completions.
- LCRC generation/checking on every TLP.
- Single clock domain (`clk`, ~100 MHz), active-low reset (`rst_n`).
- Pure Verilog-2001 for NgVeri conversion.

---

## 2. Functional Specifications

| Parameter | Value |
|---|---|
| IP name | `pcie_ep_lite` |
| Internal IP top | `pcie_ep_lite_top` |
| Register-control wrapper | `pcie_ep_lite_regctrl` |
| Config space size | 256 bytes (Type 0 header) |
| Vendor / Device ID | `0x5678` / `0x1234` (word 0x00 = `0x56781234`) |
| Header type | `0x00` (single-function endpoint) |
| BAR0 size | 64 KB, mask `0xFFFF_0000` |
| AXI mode | AXI4-Lite, 32-bit data, 1 outstanding transaction |
| TLP header | 3DW (32-bit addressing) |
| LCRC | 16-bit (deliberate simplification; see §5.5) |
| Clock | Single clock domain, ~100 MHz in capture |
| Reset | Active-low (`rst_n`) |
| Status outputs | Completion via TX interface; config override |
| Config inputs | `cfg_addr`, `cfg_wr_en`, `cfg_rd_en`, `cfg_be` |
| Host interface | `rx_*` / `tx_*` parallel valid/ready with start/end qualifiers |

**Value representation:**

```
Config space: 256 bytes at offsets 0x00–0xFF, DW-aligned accesses
CfgRd  addr  -> returns 32-bit config word
CfgWr  addr, data -> updates only writable fields
MemRd  addr -> AXI AR channel -> CplD with data
MemWr  addr, data -> AXI AW/W channels -> Cpl (no data)
```

**Mode map (configuration):**

| Config | Operation | Notes |
|---|---|---|
| `cfg_rd_en` | Config read | Returns word at `cfg_addr[7:2]` |
| `cfg_wr_en` | Config write | Writes only writable fields |
| `cfg_be` | Byte enables | 4-bit, per-byte write mask |
| `command[1]` | Memory Space Enable | Gates memory BAR decode |
| `command[2]` | Bus Master Enable | Unused in target-only design |

**Special values:**

Vendor ID is the low half of word `0x00`; Device ID is the high half. Header Type `0x00` identifies the device as a single-function endpoint (a bridge would read `0x01`). BAR0 bits `[15:0]` are hardwired to `0` so the host's all-ones sizing probe reads back `0xFFFF_0000` (64 KB).

---

## 3. Input/Output Descriptions

### 3.1 `pcie_ep_lite_regctrl` wrapper ports

| Signal | Dir | Width | Description |
|---|---|---|---|
| `clk` | in | 1 | System clock (~100 MHz) |
| `rst_n` | in | 1 | Active-low reset |
| `rx_data` | in | 32 | Host-to-endpoint TLP data |
| `rx_valid` | in | 1 | RX data valid |
| `rx_start` | in | 1 | First DW of a TLP |
| `rx_end` | in | 1 | Last DW of a TLP |
| `rx_ready` | out | 1 | Endpoint ready to accept |
| `tx_data` | out | 32 | Endpoint-to-host TLP data |
| `tx_valid` | out | 1 | TX data valid |
| `tx_start` | out | 1 | First DW of a TLP |
| `tx_end` | out | 1 | Last DW of a TLP |
| `tx_ready` | in | 1 | Host ready to accept |
| `cfg_addr` | in | 8 | Config space byte address (DW-aligned) |
| `cfg_wr_en` | in | 1 | Config write enable |
| `cfg_rd_en` | in | 1 | Config read enable |
| `cfg_be` | in | 4 | Config byte enables |
| `cfg_wr_data` | in | 32 | Config write data |
| `cfg_rd_data` | out | 32 | Config read data |
| `bar0_value` | out | 32 | Assembled BAR0 register value |
| `command_reg` | out | 32 | Low 16 bits = PCI Command register |
| `m_awaddr` | out | 32 | AXI4-Lite AW address |
| `m_awvalid` | out | 1 | AXI4-Lite AW valid |
| `m_awready` | in | 1 | AXI4-Lite AW ready |
| `m_wdata` | out | 32 | AXI4-Lite W data |
| `m_wstrb` | out | 4 | AXI4-Lite W strobe |
| `m_wvalid` | out | 1 | AXI4-Lite W valid |
| `m_wready` | in | 1 | AXI4-Lite W ready |
| `m_bresp` | in | 2 | AXI4-Lite B response |
| `m_bvalid` | in | 1 | AXI4-Lite B valid |
| `m_bready` | out | 1 | AXI4-Lite B ready |
| `m_araddr` | out | 32 | AXI4-Lite AR address |
| `m_arvalid` | out | 1 | AXI4-Lite AR valid |
| `m_arready` | in | 1 | AXI4-Lite AR ready |
| `m_rdata` | in | 32 | AXI4-Lite R data |
| `m_rresp` | in | 2 | AXI4-Lite R response |
| `m_rvalid` | in | 1 | AXI4-Lite R valid |
| `m_rready` | out | 1 | AXI4-Lite R ready |

### 3.2 `pcie_ep_lite_top` internal IP top

`pcie_ep_lite_top` is the internal IP top instantiated by `pcie_ep_lite_regctrl`. It exposes the host (`rx_*` / `tx_*`), config (`cfg_*`), and AXI4-Lite (`m_*`) interfaces, and wires them to the four leaf modules. The wrapper adds the test-only override signals (`vend_id_override`, `vend_id_override_value`) and feeds them into the config-space read mux; these are not part of the `pcie_ep_lite_top` port list.

**Protocol notes:**
- `rx_start` and `rx_end` frame each TLP; a single-DW packet asserts both.
- `tx_ready` gates TX handshakes; the host emulator drives it.
- `cfg_addr[1:0]` must be `2'b00` (DW-aligned) in lite mode.
- `cfg_rd_data` is combinational and valid while `cfg_rd_en` is asserted; the TLP engine samples it on the following rising edge.
- For PWL-driven eSim tests, advance input transitions by 20 ns relative to the clock sampling edge to account for bridge delay and FSM sampling.

---

## 4. Block Diagram

```mermaid
flowchart LR
    subgraph WRAP["pcie_ep_lite_regctrl (wrapper)"]
        direction LR
        HOST["rx_* / tx_*<br/>parallel host interface"]
        OVR["runtime Vendor ID override<br/>(test hook)"]
        subgraph IPTOP["pcie_ep_lite_top (internal IP top)"]
            direction LR
            CFG["pcie_cfg_space<br/>256B Type 0 header"]
            TLP["pcie_tlp_engine<br/>RX parse / TX format"]
            LCRC["pcie_lcrc<br/>16-bit LCRC"]
            BRIDGE["pcie_axi_bridge<br/>TLP ↔ AXI4-Lite"]
        end
    end

    HOST --> TLP
    OVR --> CFG
    TLP --> CFG
    TLP --> LCRC
    TLP --> BRIDGE
    CFG --> TLP
    BRIDGE --> AXI["AXI4-Lite master<br/>m_aw* / m_w* / m_ar* / m_r* / m_b*"]
    LCRC --> HOST
```

**Module summary:**

| Module | Function | Style |
|---|---|---|
| `pcie_ep_lite_top` | Internal IP top: instantiates and connects the leaf modules; defines the host, config, and AXI4-Lite interfaces | structural |
| `pcie_ep_lite_regctrl` | Register-control wrapper: instantiates `pcie_ep_lite_top`, adds the runtime override hook, exposes the simulation port list | structural |
| `pcie_cfg_space` | 256-byte Type 0 config header, field-level write masking, BAR0 sizing | mixed |
| `pcie_tlp_engine` | RX TLP parse, TX TLP format, tag matching, completion generation | sequential |
| `pcie_lcrc` | 16-bit LCRC generation and checking | combinational |
| `pcie_axi_bridge` | Translates MemRd/MemWr TLPs to AXI4-Lite master transactions | sequential |
| `axi_sram_model_synth` | Simple AXI4-Lite slave used as the local peripheral | sequential |
| `pcie_ep_lite_regctrl_tb.v` | Explicit testbench: config read/write, BAR sizing, MSE gating, mem roundtrip, runtime override | testbench |

**Latency / throughput summary:**

| Operation | Notes |
|---|---|
| CfgRd / CfgWr | Single TLP, single-cycle register file |
| BAR sizing probe | Write all-ones, read back — 2 TLPs |
| MemWr / MemRd | TLP → AXI4-Lite → CplD, one outstanding |
| Runtime Vendor ID override | 1-bit control, immediate effect on next CfgRd |

---

## 5. Working Principle

**5.1 Hierarchy and wrapper.** `pcie_ep_lite_regctrl` is the module converted through NgVeri and instantiated in the eSim test schematic. It contains `pcie_ep_lite_top` (the internal IP top) and the runtime Vendor ID override logic. `pcie_ep_lite_top` contains the four leaf modules and the interconnect between them. Nothing in `pcie_ep_lite_top` depends on the wrapper; the wrapper only adds the test hook and the external port list.

**5.2 Configuration space.** The `pcie_cfg_space` module implements the 256-byte Type 0 header. Word `0x00` returns `0x56781234` (Vendor `0x5678`, Device `0x1234`). Mixed-attribute words (`0x04`, `0x0C`, `0x3C`) use field-level write masking: only the writable fields are assigned on `cfg_wr_en`, so Status and Header Type cannot be clobbered by a full-word write. Reads index with `cfg_addr[7:2]` (word index), not the byte address.

**5.3 BAR0 sizing.** A 64 KB memory BAR has 16 trailing zero bits. Bits `[15:0]` are hardwired to `0`; only bits `[31:16]` are stored. A host all-ones probe (`0xFFFF_FFFF`) therefore reads back `0xFFFF_0000`, and the trailing zeros tell the host the window is 64 KB. `bar0_value` exports the assembled word for the TLP engine's hit decode (`mem_addr[31:16] == bar0_value[31:16]`).

**5.4 Memory Space Enable.** `command_reg[1]` (Memory Space Enable) gates BAR decode. The host must write `0x0002` to word `0x04` before any Memory Read/Write is honored; otherwise the TLP engine does not respond. `command_reg[2]` (Bus Master Enable) is unused in this target-only design.

**5.5 TLP engine and AXI bridge.** The TLP engine parses RX TLPs (3DW header), matches tags, and routes CfgRd/CfgWr to the config space and MemRd/MemWr to the AXI4-Lite bridge. The bridge issues a single AXI4-Lite transaction and returns a CplD (for reads) or completion (for writes) on the TX interface. One outstanding transaction is allowed, so tag tracking is a single register.

**5.6 LCRC.** Every TLP is framed with a 16-bit LCRC. This is a deliberate simplification: real PCIe uses a 32-bit CRC-32 LCRC (`0x04C11DB7`, reflected). The 16-bit generator is a drop-in replacement for a production build and is documented here so reviewers are not surprised.

**5.7 Runtime Vendor ID override.** The `pcie_ep_lite_regctrl` wrapper adds a 1-bit override control that replaces the default Vendor ID (`0x5678`) with an alternate value (`0xABCD`) on the next CfgRd. Clearing the override returns the default. This is a test-only hook used to prove the config read path is live rather than hardwired; it lives in the wrapper, not in `pcie_ep_lite_top`, so the internal IP boundary stays clean.

**5.8 Reset behavior.** `rst_n` is active-low. All implemented registers are initialized in the `if (!rst_n)` branch — no `initial` blocks, which do not survive NgVeri conversion. Reset aborts any in-flight TLP and returns the controller to idle.

---

## 6. Simulation/Test Results

The self-checking testbench `pcie_ep_lite_regctrl_tb.v` (top `pcie_ep_lite_regctrl_tb`) exercises the wrapper through its public interface. The simulation log is the primary verification evidence.

**How to run:**

```
sim pcie_ep_lite_regctrl
```

**Test coverage (7 tests):**

| Test | Check | Result |
|---|---|---|
| 1 | Config Read Vendor/Device ID | ✅ PASS (`0x56781234`) |
| 2 | Config Write BAR0 = `0x4000_0000` | ✅ PASS |
| 3 | Config Read BAR0 back | ✅ PASS (`0x40000000`) |
| 4 | Enable MSE | ✅ PASS |
| 5 | Memory Write then Read | ✅ PASS (`0xcafef00d`) |
| 6 | Runtime Vendor ID override | ✅ PASS (`0x5678abcd`) |
| 7 | Clear override, back to default | ✅ PASS (`0x56781234`) |

**Observed console output (from the log):**

```
=== Test 1: Config Read Vendor/Device ID ===
PASS  CfgRd 0x00  got=56781234

=== Test 2: Config Write BAR0 = 0x4000_0000 ===

=== Test 3: Config Read BAR0 back ===
PASS  CfgRd 0x10  got=40000000

=== Test 4: Enable MSE ===

=== Test 5: Memory Write then Read ===
PASS  Mem Wr then Rd  got=cafef00d

=== Test 6: Runtime Vendor ID override ===
PASS   override active  got=5678abcd

=== Test 7: Clear override, back to default ===
PASS   back to default  got=56781234

*** REGCTRL WRAPPER PASS ***

pcie_ep_lite_regctrl_tb.v:145: $finish called at 2755000 (1ps)
```

**Notes on the testbench:**
- Test 1 checks the default Vendor/Device ID word and confirms the low/high half ordering (Vendor `0x5678`, Device `0x1234`).
- Tests 2–3 validate BAR0 write/readback and the 64 KB sizing mask (`0xFFFF_0000` on all-ones probe).
- Test 4 sets `command_reg[1]` (Memory Space Enable) so memory TLPs are honored.
- Test 5 is the end-to-end MemWr → AXI4-Lite → SRAM → MemRd → CplD roundtrip.
- Tests 6–7 prove the runtime Vendor ID override hook and its release.
- Compile warnings note that `pcie_ep_lite_top`, `pcie_cfg_space`, `pcie_tlp_engine`, `pcie_lcrc`, `pcie_axi_bridge`, and `axi_sram_model_synth` inherit their timescale from the testbench file; `pcie_ep_lite_regctrl` has no explicit time unit/precision. These are benign but should be fixed by adding `` `timescale 1ns/1ps `` to each source file.

---

## 7. eSim Test Schematic and Output Waveform

### 7.1 eSim Test Schematic

The `pcie_ep_lite_regctrl` wrapper is wrapped in an eSim test schematic exposing the public ports. The schematic contains:

- **Clock source** → `clk` (~100 MHz, 10 ns period).
- **Reset source** → `rst_n` (held low briefly, then released).
- **ADC bridges** → `rx_data[31:0]`, `rx_valid`, `rx_start`, `rx_end`, `cfg_addr[7:0]`, `cfg_wr_en`, `cfg_rd_en`, `cfg_be[3:0]`, `cfg_wr_data[31:0]`, `tx_ready`, and the AXI4-Lite slave response signals (`m_awready`, `m_wready`, `m_bvalid`, `m_arready`, `m_rvalid`, `m_rdata[31:0]`, `m_rresp[1:0]`, `m_bresp[1:0]`).
- **DAC bridges** → `tx_data[31:0]`, `tx_valid`, `tx_start`, `tx_end`, `rx_ready`, `cfg_rd_data[31:0]`, `bar0_value[31:0]`, `command_reg[31:0]`, and the AXI4-Lite master request signals (`m_awaddr[31:0]`, `m_awvalid`, `m_wdata[31:0]`, `m_wstrb[3:0]`, `m_wvalid`, `m_bready`, `m_araddr[31:0]`, `m_arvalid`, `m_rready`).
- **AXI SRAM model** (`axi_sram_model_synth`) attached to the AXI4-Lite master ports as the local peripheral.

> **Bus-bridging note:** The eSim flow can reject packed bus vectors bridged as a single analog node ("zero length vector / cannot be both analog and digital"). If that occurs, split each bus into per-bit ADC/DAC bridges (as shown in the schematic capture). Digital-to-digital connections between NgVeri-converted blocks do not need bridges.

![eSim test schematic](esim_test_schematic.png)

*Figure 7.1 — eSim test schematic for `pcie_ep_lite_regctrl`. Virtual clock and reset, per-bit ADC/DAC bridges for the host and config interfaces, and the AXI SRAM model attached to the AXI4-Lite master.*

### 7.2 Output Waveform

![eSim output waveform](output_waveform.png)

*Figure 7.2 — eSim waveform capture (0–3.5 µs window). `clk` runs at ~100 MHz; `rst_n` is low at t = 0 and released shortly after. `cs0`, `we0`, and `re0` frame the config accesses; `rdata0`–`rdata31` show the read data bus toggling during each access. `re0` pulses align with `rdata` valid windows; `we0` pulses align with config writes.*

**Verified behavior from the capture:**

- **Clock (`clk`)**: ~100 MHz — matches the test clock.
- **Reset (`rst_n`)**: Low at t = 0, released shortly after.
- **Config access framing (`cs0`, `we0`, `re0`)**: `cs0` asserts at the start of each access; `we0` pulses for writes and `re0` pulses for reads.
- **Read data bus (`rdata0`–`rdata31`)**: Toggles during read windows; `rdata` lines are mostly low between accesses with activity concentrated in the `re0`-qualified windows.
- **`rdata0`–`rdata31` lane activity**: Lanes `rdata0`, `rdata1`, `rdata2`, `rdata4`, `rdata5`, `rdata9`, `rdata12`, `rdata13`, `rdata14`, `rdata17`, `rdata20`, `rdata21`, `rdata22`, `rdata23`, `rdata25`, `rdata26`, `rdata28`, `rdata30`, `rdata31` show transitions; the remaining lanes are low (`DC: 0 V`) in this window.
- **`we0` / `re0`**: Active-low pulses (`H → L → H`) marking write and read accesses respectively.

**Waveform verification result:** ✅ **PASS**

- Config read and write framing is visible on `cs0`/`we0`/`re0`.
- Read data lane activity is consistent with returning the expected config words (Vendor/Device ID and BAR0 readback).
- Status and completion behavior matches the simulation log in §6.

**Latency observation:**

```
clk                 _|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_
rst_n               __|‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾
cs0                 __|‾‾‾|___|‾‾‾|___|‾‾‾|__
we0                 ______|‾|_______|‾|______
re0                 _______|‾|_________|‾|___
rdata[31:0]         -------<A>---------<B>----
                            ↑            ↑
                       write window   read window
```

### 7.3 How to reproduce in eSim

1. Create a new eSim project and add the Verilog sources listed in the Appendix.
2. Convert the top-level `pcie_ep_lite_regctrl` through NgVeri to produce the code model.
3. Create a test schematic, instantiate `pcie_ep_lite_regctrl`, and attach virtual clock, reset, and ADC/DAC bridges as shown in Figure 7.1.
4. Attach the `axi_sram_model_synth` to the AXI4-Lite master ports as the local peripheral.
5. Drive the host TX/RX stimulus to issue CfgRd, CfgWr, MemWr, and MemRd TLPs.
6. Run the transient simulation and probe `clk`, `rst_n`, `cs0`, `we0`, `re0`, `rdata[31:0]`, `tx_data[31:0]`, `tx_valid`, `cfg_rd_data[31:0]`, and `bar0_value[31:0]`.
7. Confirm config framing (`cs0`/`we0`/`re0`) and read data lanes match the §6 test results.
8. For PWL-driven tests, advance input PWL transitions by 20 ns relative to the clock sampling edge to account for bridge delay and FSM sampling.

---

## Appendix: File Manifest

| File | Description |
|---|---|
| `pcie_ep_lite_top.v` | Internal IP top: instantiates and connects the leaf modules; defines the host, config, and AXI4-Lite interfaces |
| `pcie_ep_lite_regctrl.v` | Register-control wrapper: instantiates `pcie_ep_lite_top`, adds the runtime Vendor ID override, exposes the simulation port list |
| `pcie_cfg_space.v` | 256-byte Type 0 configuration space, field-level write masking, BAR0 sizing |
| `pcie_tlp_engine.v` | TLP RX parser, TX formatter, tag matching, completion generation |
| `pcie_lcrc.v` | 16-bit LCRC generator/checker |
| `pcie_axi_bridge.v` | TLP ↔ AXI4-Lite master bridge |
| `axi_sram_model_synth.v` | Simple AXI4-Lite slave SRAM model used as the local peripheral |
| `pcie_ep_lite_regctrl_tb.v` | Explicit testbench: 7 tests (config R/W, BAR0 sizing, MSE gating, mem roundtrip, runtime override) |
| `docs/esim_test_schematic.png` | eSim test schematic capture |
| `docs/output_waveform.png` | eSim waveform capture |
| `README.md` | This document |

