# speck32_64 — SPECK 32/64 Lightweight Cipher IP

**Domain:** Lightweight Hardware Cryptography and IoT Security

## Description

An iterative 22-round Add-Rotate-Xor (ARX) block cipher implementing SPECK 32/64 with a 32-bit plaintext/ciphertext block and 64-bit secret key. Uses zero-gate circular bit rotations (`ror7`, `rol2`) and on-the-fly round-key scheduling for compact constant-time encryption.

## Block Diagram

![SPECK 32/64 Lightweight Cipher IP Block Diagram](block_diagram.png)

## Port Interface

| Port Name | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | System clock (rising-edge triggered) |
| `rst_n` | Input | 1 | Asynchronous active-low reset |
| `start` | Input | 1 | Start encryption strobe |
| `plaintext[31:0]` | Input | 32 | 32-bit plaintext block `{x, y}` |
| `key[63:0]` | Input | 64 | 64-bit secret key |
| `ciphertext[31:0]` | Output | 32 | 32-bit encrypted ciphertext block |
| `busy` | Output | 1 | HIGH during 22-round execution |
| `done` | Output | 1 | HIGH when ciphertext is valid |

## Contact & Attribution

- **Author:** Vedika Deepak Bhagyawant (B.Tech Electronics Engineering, NIELIT Chhatrapati Sambhajinagar)
- **GitHub:** [@vedikabhagyawant03-maker](https://github.com/vedikabhagyawant03-maker)
- **Program:** FOSSEE Semester Long Internship (Autumn 2026), IIT Bombay
