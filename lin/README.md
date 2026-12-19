# LIN Communication Protocol Transceiver (LIN)

## Description

A synthesizable Verilog implementation of a Local Interconnect Network (LIN) single-master / single-slave serial protocol transceiver (`lin_top`, `lin_master`, `lin_slave`) designed for FOSSEE eSim 2.6 mixed-signal simulation via NgVeri. The IP demonstrates LIN header transmission (13-bit dominant Sync Break, Break Delimiter, `0x55` Sync byte, Protected Identifier byte), slave payload transmission, and enhanced checksum validation over a shared wired-AND/NOR `lin_bus`.

## Features

- Synthesizable `lin_master` and `lin_slave` FSM controllers sharing a parameterized 8N1 UART transceiver (`lin_uart_tx`, `lin_uart_rx`, default `CLKS_PER_BIT = 16`).
- Combinational LIN Protected Identifier (PID) parity generator (`lin_pid`: computes `P0` and `P1` from 6-bit ID `6'h10` to produce `8'h50`).
- Enhanced LIN checksum engine (`lin_checksum`) using carry wrap-around addition across `pid` and four data bytes followed by bitwise inversion.
- Shared bus arbitration model (`lin_bus = ~(master_drive_low | slave_drive_low)`) implemented combinational in `lin_top` and with an eSim `d_nor` gate in schematic simulation.
- Status flags for `busy`, `response_valid`, and `checksum_error`, along with a 32-bit `response_data` register.

## Architecture

```mermaid
flowchart LR
    CLK["clk / reset / start"] --> MASTER["lin_master (U3)"]
    MASTER -->|"Generated PID 0x50"| PID["lin_pid"]
    MASTER -->|"TX Byte"| MTX["lin_uart_tx"]
    MTX -->|"master_drive_low"| BUS["Shared lin_bus (d_nor)"]
    BUS -->|"lin_bus"| MRX["lin_uart_rx"]
    MRX -->|"RX Bytes + Checksum"| CHK_M["lin_checksum (Master)"]
    MASTER --> OUT["response_data[31:0], response_valid, checksum_error, busy"]

    BUS -->|"lin_bus"| SLAVE["lin_slave (U8)"]
    SLAVE -->|"Detect >= 11-bit Break / 0x55 / 0x50"| SRX["lin_uart_rx"]
    SLAVE -->|"Fixed 4B Data + Enhanced Checksum"| STX["lin_uart_tx"]
    STX -->|"slave_drive_low"| BUS
    SLAVE --> CHK_S["lin_checksum (Slave)"]
```

## Project Contents

- `esim_files/`: Contains all Verilog RTL modules (`lin_top.v`, `lin_master.v`, `lin_slave.v`, `lin_pid.v`, `lin_checksum.v`, `lin_uart_tx.v`, `lin_uart_rx.v`), eSim project and KiCad schematic (`LIN.proj`, `LIN.kicad_sch`), generated netlists (`LIN.cir`, `LIN.cir.out`, `LIN.net`), transient `analysis`, and `LIN_Previous_Values.xml`.
- `waveforms/`: Contains the schematic capture (`SCHEMATIC_LIN.png`) and eSim/Ngspice simulation plots (`clk.png`, `START.png`, `LIN_BUS.png`, `BUSY.png`, `VALID.png`, `ERROR.png`, `DATA0.png`–`DATA7.png`, and `DATA0_8BIT_COMBINED.png`).

## Verification

- **Mixed-signal eSim/Ngspice simulation (`15 ms`, `100 kHz` clock / `6.25 kbps` with `CLKS_PER_BIT = 16`):** Confirmed active transmission of the 13-bit Break, 1-bit Delimiter, `0x55` Sync byte, `0x50` PID (`6'h10`), slave data response (`0xCD`, `0xAB`, `0x34`, `0x12`), and enhanced checksum `0xEF`, followed by `VALID` (`response_valid`) going HIGH, `BUSY` deasserting, `ERROR` (`checksum_error`) staying LOW, and `DATA0`–`DATA7` matching `8'hCD` (`response_data[7:0]`).
- **Standalone C++ harness:** The original workspace also includes a Verilator testbench (`sim_main.cpp`) instantiating `lin_top`, though no standalone Verilator execution log was stored in the workspace.

## Limitations

- Master-initiated single fixed-ID (`6'h10`, PID `0x50`) transaction only; does not implement a full LIN schedule table, dynamic frame table, sleep/wake-up management, or bus-timeout recovery (`WAIT_RESPONSE` waits indefinitely for slave bytes).
- `lin_slave` responds only with hardcoded 4-byte payload constants (`8'hCD`, `8'hAB`, `8'h34`, `8'h12`).
- `lin_slave` declares localparam `CHECK_PID` (`4'd4`) unused in its `case (state)` block, and `esim_files/LIN.kicad_sch` leaves `response_data[31:8]` unconnected while probing `DATA0`–`DATA7`.
- `waveforms/SCHEMATIC_LIN.png` shows an earlier capture using `VPULSE_PSPICE` symbols, whereas `esim_files/LIN.kicad_sch` uses `eSim_Sources:pulse`.
