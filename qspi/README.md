# QSPI Flash Controller (QSPI)

## Description

A synthesizable Verilog SPI/QSPI flash memory master controller (`qspi_flash_controller`) operating in SPI Mode 0 (`CPOL = 0`, `CPHA = 0`) based on the Winbond W25Q64JV command set (`1-1-1` and `1-1-4` instructions), designed for FOSSEE eSim 2.6 mixed-signal simulation via NgVeri. Explicit unidirectional/enable signals (`flash_io_out[3:0]`, `flash_io_oe[3:0]`, `flash_io_in[3:0]`) replace bidirectional `inout` ports for XSPICE/NgVeri compatibility.

## Features

- Parameterizable SCLK divider (`CLK_DIV >= 1`, default `2`, yielding `SCLK = clk / (2 * CLK_DIV)`) and maximum burst length (`MAX_TRANSFER_LEN = 16` default, up to `256` bytes with 256-byte page-boundary write guard).
- Implemented commands (`operation[2:0]`) and transfer modes:
  - `3'b000` (`OP_WRITE_ENABLE`): `0x06` Write Enable (`1-0-0`, opcode only)
  - `3'b001` (`OP_READ_STATUS`): `0x05` Read Status Register (`1-0-1`, 1-bit TX cmd / 1-bit RX on `flash_io_in[1]`)
  - `3'b010` (`OP_NORMAL_READ`): `0x03` Normal Read (`1-1-1`, 1-bit TX cmd + 24-bit addr / 1-bit RX on `IO1`)
  - `3'b011` (`OP_QUAD_READ`): `0x6B` Quad Output Fast Read (`1-1-4`, 1-bit TX cmd + 24-bit addr + `8` dummy SCLK cycles / 4-bit RX on `IO[3:0]`)
  - `3'b100` (`OP_PAGE_PROGRAM`): `0x02` Page Program (`1-1-1`, 1-bit TX cmd + 24-bit addr + 1-bit TX on `IO0`)
  - `3'b101` (`OP_QUAD_PAGE_PROGRAM`): `0x32` Quad Input Page Program (`1-1-4`, 1-bit TX cmd + 24-bit addr / 4-bit TX on `IO[3:0]`)
  - `3'b110` (`OP_SECTOR_ERASE`): `0x20` 4 KB Sector Erase (`1-1-0`, 1-bit TX cmd + 24-bit addr)
  - `3'b111` (`OP_INVALID`): triggers `error` strobe.
- Request validation rejecting invalid `operation`, `transfer_len == 0`, `transfer_len > MAX_TRANSFER_LEN`, or writes crossing a 256-byte page boundary (`address[7:0] + transfer_len > 256`).
- Host streaming handshake (`tx_valid`/`tx_ready`, `rx_valid`/`rx_ready`) and 12-state controller FSM (`ST_IDLE` through `ST_ERROR`).

## Architecture

```mermaid
flowchart LR
    HOST["Host Interface: clk, rst_n, start, operation[2:0], address[23:0], transfer_len[7:0]"] --> FSM["Command Decoder & 12-State FSM (qspi_flash_controller)"]
    TXH["tx_data[7:0], tx_valid / tx_ready"] --> FSM
    FSM --> RXH["rx_data[7:0], rx_valid / rx_ready"]
    FSM --> STAT["busy, done, error"]
    FSM -->|"SPI Mode 0 (1-1-1 / 1-1-4 + 8 Dummy Cycles)"| FLASH["Flash Bus: flash_cs_n, flash_sclk, flash_io_out[3:0], flash_io_oe[3:0], flash_io_in[3:0]"]
```

## Project Contents

- `esim_files/`: Contains `qspi_flash_controller.v`, eSim project and KiCad schematic (`QSPI_Flash.proj`, `QSPI_Flash.kicad_sch`), generated netlists (`QSPI_Flash.cir`, `QSPI_Flash.cir.out`, `QSPI_Flash.net`), and `analysis`.
- `waveforms/`: Contains `Schematic.png` and eight Ngspice waveform captures (`Full Transaction Overview _Host Control.png`, `overall waveform 1.png`, `overall waveform 2.png`, `Reset_Write Enable 06h.png`, `Quad Page Program 32h.png`, `Quad Page Program 32h tx lane.png`, `Quad Output Fast Read 6bh.png`, `Received Byte.png`).

## Verification

- **Icarus Verilog testbench (`tb_qspi_flash_controller.v` against behavioral flash model `qspi_flash_model.v`; log `sim_qspi.log`):** `12 / 12` tests passed with `0` failed tests and `0` bus contention errors, verifying Reset/Idle, Write Enable (`06h`), Normal Page Program (`02h`), Normal Read (`03h`), Status Register (`05h` WEL/WIP), Quad Input Page Program (`32h`), Quad Output Fast Read (`6Bh` with 8 dummy cycles), write-without-WEL protection, Sector Erase (`20h`) and isolation, post-erase reads, invalid-request error handling, and `rx_ready` backpressure.
- **Mixed-signal eSim/Ngspice simulation (`4 ms` transient at `100 kHz` `clk0`, `25 kHz` `flash_sclk0`):** Captured in `waveforms/`, exercising `06h` Write Enable, `32h` Quad Page Program (`flash_io_oe[3:0] = 4'b1111` during quad data), and `6Bh` Quad Output Fast Read (`rx_valid0` strobe and reconstructed `rx_data0`–`rx_data7`).

## Limitations

- Supports SPI Mode 0 (`CPOL = 0`, `CPHA = 0`) and single-lane command/address phases (`1-0-0`, `1-0-1`, `1-1-0`, `1-1-1`, `1-1-4`) only; does not support Dual SPI (`3Bh`/`BBh`), Quad I/O address (`EBh`, `1-4-4`), QPI (`4-4-4`), 4-byte addressing, JEDEC ID (`9Fh`), or automatic WIP status polling.
- Requires external tri-state adaptation if wired directly to physical `IO[3:0]` pins due to split `flash_io_out` / `flash_io_oe` / `flash_io_in` ports.
- `esim_files/QSPI_Flash.kicad_sch` ties address, length, `tx_data`, and `flash_io_in` lines to fixed PWL test levels (`in_0`/`in_1`) rather than instantiating a separate Ngspice flash memory model during schematic simulation.
