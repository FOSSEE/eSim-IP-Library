# bch_15_7 - BCH(15,7) Encoder and Decoder

## Description
BCH(15,7) is a binary cyclic error-correcting code. It takes 7 data bits and adds 8 parity bits to form a 15-bit codeword. The code has minimum distance 5, so it can correct up to 2 bit errors in a codeword.

This IP is a BCH(15,7) encoder and decoder written in Verilog for eSim. The top module `bch_codec_top` contains the encoder and the decoder. An `error_mask` input is XORed with the codeword to inject errors, so the whole IP can be tested on a single eSim block.

## How It Works
- **Generator polynomial:** g(x) = x^8 + x^7 + x^6 + x^4 + 1 (0x1D1).
- **Encoder (`bch_encoder`):** systematic. `codeword[14:8]` is the data and `codeword[7:0]` is the remainder of data(x)·x^8 divided by g(x). The output is registered (1 clock latency).
- **Error injection:** `error_mask[14:0]` is XORed with the codeword before it reaches the decoder. Set it to 0 for an ideal channel.
- **Syndrome (`bch_syndrome`):** s(x) = r(x) mod g(x). The syndrome is zero if and only if the received word is a valid codeword.
- **Error locator (`bch_error_locator`):** because d_min = 5, all 121 error patterns of weight 0, 1 or 2 (1 + 15 + 105) have a unique syndrome. The syndrome-to-pattern table is built by constant-folding loops at synthesis time, so no manual ROM is needed.
- **Corrector (`bch_corrector`):** XORs the error pattern with the received word. If the error is uncorrectable, the word is passed through unchanged.
- **Decoder (`bch_decoder`):** outputs the 7 data bits, an `error_detected` flag, the number of errors corrected (`num_errors`) and an `uncorrectable` flag for more than 2 errors.

## Block Diagram
![Block diagram](block_diagram_bch15_7.png.jpeg)

## Ports
| Direction | Port | Description |
|-----------|------|-------------|
| Input | `clk`, `rst_n` | Clock and active-low reset |
| Input | `data_valid` | Marks valid input data |
| Input | `data_in[6:0]` | Data to encode |
| Input | `error_mask[14:0]` | Bits to flip in the codeword, to inject errors |
| Output | `codeword[14:0]` | Encoded codeword |
| Output | `data_out[6:0]` | Decoded data |
| Output | `dec_valid` | Decoded data is valid |
| Output | `error_detected` | An error was found in the received word |
| Output | `num_errors[1:0]` | Number of errors corrected |
| Output | `uncorrectable` | More errors than the code can correct |

The `bch_codec_top` symbol in eSim has 52 pins: 25 inputs and 27 outputs. Buses are shown bit by bit, for example `data_in6` to `data_in0`.

## Folder Structure
```
bch_15_7/
├── README.md
├── block_diagram_bch15_7.png.jpeg   block diagram
├── block_diagram_bch15_7.pdf        block diagram (PDF)
├── simulation_bch15_7.png           eSim simulation waveform
├── esim_project/                    eSim test circuit project files
└── verilog/                         Verilog design and testbench
```

## Verilog Files
| File | Purpose |
|------|---------|
| `bch_encoder.v` | Systematic BCH(15,7) encoder |
| `bch_syndrome.v` | Syndrome calculator |
| `bch_error_locator.v` | Maps the syndrome to a 15-bit error pattern |
| `bch_corrector.v` | XORs the error pattern with the received word |
| `bch_decoder.v` | Decoder: syndrome, error locator and corrector |
| `bch_codec_top.v` | Top module: encoder, error injection and decoder |
| `tb_bch_codec.v` | Exhaustive self-checking testbench |

## Testbench
`tb_bch_codec.v` sends all 128 messages, each with:
1. No error
2. Every one of the 15 single-bit errors
3. Every one of the 105 double-bit errors

That is 128 x 121 = 15488 cases. It checks that the decoded data equals the original data each time and prints `ALL TESTS PASSED` when there are no failures. It ends with one demonstration word for the waveform, and also includes a few 3-error cases, which are not always correctable.

## eSim Test Circuit
Pulse sources drive the clock, reset, `data_valid`, the 7 data bits and the 15 error-mask bits through ADC bridges. The `codeword`, `data_out` and status outputs return through DAC bridges to the plots. The transient analysis runs for 4 ms. The schematic is in the `esim_project` folder.

## Simulation Result
![Simulation waveform](simulation_bch15_7.png)

| Signal | What it shows |
|--------|---------------|
| `codeword` | Changes as the input data changes |
| `data_out` | Follows the data and recovers it |
| `dec_valid` | Marks when the decoded data is valid |
| `error_detected` | Pulses when an error is present in the received word |
| `num_errors` | Changes with the detected errors |
| `uncorrectable` | Stays at 0 V throughout the run |

The encoder and decoder work together in eSim: data is encoded, errors are detected, and the data is recovered. No word exceeded the correction capability of the code.

**Next test:** try words with more than 2 errors to see `uncorrectable` go high.

## contact
Shaik Yasmin, RGUKT Nuzvid

eSim Digital IP Design Internship 2026, FOSSEE, IIT Bombay
