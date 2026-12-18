// =============================================================================
// Module  : huffman_encoder
// Project : Static Huffman Encoder Core
// Author  : FOSSEE Internship
// Date    : 2026-11-04
//
// Description:
//   Accepts one 8-bit input symbol per clock, looks up a pre-defined static
//   Huffman code table, and streams packed 8-bit output bytes.
//
//   Huffman Table (8 symbols, prefix-free):
//   Symbol | ASCII  | Code (MSB first) | Length
//   -------|--------|------------------|-------
//     A    | 8'h41  |  00              |  2
//     B    | 8'h42  |  01              |  2
//     C    | 8'h43  |  100             |  3
//     D    | 8'h44  |  101             |  3
//     E    | 8'h45  |  110             |  3
//     F    | 8'h46  |  1110            |  4
//     G    | 8'h47  |  11110           |  5
//     H    | 8'h48  |  11111           |  5
//
//   Bit-packing: codes shifted MSB-first into internal accumulator.
//   When >= 8 bits accumulate, top 8 bits output on out_byte (out_valid=1).
//   After in_last=1, remaining bits are zero-padded and flushed.
//
// Interface:
//   clk       - system clock (rising edge)
//   rst_n     - active-low synchronous reset
//   in_valid  - pulse high when in_symbol is valid
//   in_last   - pulse high with the final symbol to trigger flush
//   in_symbol - 8-bit input symbol (ASCII)
//   out_byte  - 8-bit packed Huffman output
//   out_valid - high for one cycle when out_byte is valid
//   busy      - high while core is processing or flushing
// =============================================================================

module huffman_encoder (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       in_valid,
    input  wire       in_last,
    input  wire [7:0] in_symbol,
    output reg  [7:0] out_byte,
    output reg        out_valid,
    output reg        busy
);

    // 32-bit MSB-aligned bit accumulator + 5-bit fill count
    reg [31:0] acc;
    reg [ 4:0] acc_bits;
    reg        flushing;

    // Huffman LUT output: {8-bit MSB-aligned code, 4-bit length}
    reg [11:0] lut_out;

    always @(*) begin
        case (in_symbol)
            8'h41: lut_out = {8'b0000_0000, 4'd2}; // A -> 00
            8'h42: lut_out = {8'b0100_0000, 4'd2}; // B -> 01
            8'h43: lut_out = {8'b1000_0000, 4'd3}; // C -> 100
            8'h44: lut_out = {8'b1010_0000, 4'd3}; // D -> 101
            8'h45: lut_out = {8'b1100_0000, 4'd3}; // E -> 110
            8'h46: lut_out = {8'b1110_0000, 4'd4}; // F -> 1110
            8'h47: lut_out = {8'b1111_0000, 4'd5}; // G -> 11110
            8'h48: lut_out = {8'b1111_1000, 4'd5}; // H -> 11111
            default: lut_out = 12'd0;               // unknown -> NOP
        endcase
    end

    wire [7:0] code_byte = lut_out[11:4];
    wire [3:0] code_len  = lut_out[3:0];

    always @(posedge clk) begin
        if (!rst_n) begin
            acc       <= 32'd0;
            acc_bits  <= 5'd0;
            out_byte  <= 8'd0;
            out_valid <= 1'b0;
            busy      <= 1'b0;
            flushing  <= 1'b0;
        end else begin
            out_valid <= 1'b0;

            // STEP 1: Absorb new symbol
            if (in_valid && !flushing) begin
                busy     <= 1'b1;
                acc      <= acc | ({24'd0, code_byte} << (24 - acc_bits));
                acc_bits <= acc_bits + {1'b0, code_len};
                if (in_last)
                    flushing <= 1'b1;
            end

            // STEP 2: Drain one full byte per clock
            if (acc_bits >= 5'd8) begin
                out_byte  <= acc[31:24];
                out_valid <= 1'b1;
                acc       <= acc << 8;
                acc_bits  <= acc_bits - 5'd8;
            end

            // STEP 3: Flush remaining partial byte after in_last
            if (flushing && (acc_bits > 5'd0) && (acc_bits < 5'd8)) begin
                out_byte  <= acc[31:24];
                out_valid <= 1'b1;
                acc       <= 32'd0;
                acc_bits  <= 5'd0;
                flushing  <= 1'b0;
                busy      <= 1'b0;
            end

            if (flushing && acc_bits == 5'd0) begin
                flushing <= 1'b0;
                busy     <= 1'b0;
            end
        end
    end

endmodule
