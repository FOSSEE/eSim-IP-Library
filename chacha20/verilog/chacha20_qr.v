// ============================================================
// chacha20_qr.v
// ChaCha20 Quarter Round (purely combinational)
// Ref: RFC 8439, section 2.1
//   a += b; d ^= a; d <<<= 16;
//   c += d; b ^= c; b <<<= 12;
//   a += b; d ^= a; d <<<= 8;
//   c += d; b ^= c; b <<<= 7;
// ============================================================
module chacha20_qr (
    input  wire [31:0] a_in,
    input  wire [31:0] b_in,
    input  wire [31:0] c_in,
    input  wire [31:0] d_in,
    output wire [31:0] a_out,
    output wire [31:0] b_out,
    output wire [31:0] c_out,
    output wire [31:0] d_out
);
    wire [31:0] a1 = a_in + b_in;
    wire [31:0] d1 = d_in ^ a1;
    wire [31:0] d2 = {d1[15:0], d1[31:16]};      // rotl 16

    wire [31:0] c1 = c_in + d2;
    wire [31:0] b1 = b_in ^ c1;
    wire [31:0] b2 = {b1[19:0], b1[31:20]};      // rotl 12

    wire [31:0] a2 = a1 + b2;
    wire [31:0] d3 = d2 ^ a2;
    wire [31:0] d4 = {d3[23:0], d3[31:24]};      // rotl 8

    wire [31:0] c2 = c1 + d4;
    wire [31:0] b3 = b2 ^ c2;
    wire [31:0] b4 = {b3[24:0], b3[31:25]};      // rotl 7

    assign a_out = a2;
    assign b_out = b4;
    assign c_out = c2;
    assign d_out = d4;
endmodule
