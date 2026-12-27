`timescale 1ns/1ps
`include "pqc_pkg.vh"

// FIPS-203 Compress_d:
//   y = floor(((x << d) + floor(q/2)) / q) mod 2^d
// Implemented with a magic reciprocal M = ceil(2^36 / q) = 20642679
module pqc_compress (
  input  wire [11:0] x_in,
  input  wire [1:0]  d_sel,
  output wire [10:0] y_out
);
  reg [3:0] d_val;
  always @(*) case (d_sel)
    2'd0: d_val = 4'd4;
    2'd1: d_val = 4'd10;
    2'd2: d_val = 4'd11;
    default: d_val = 4'd10;
  endcase

  // n = (x << d) + 1664   (<= 2^23)
  wire [22:0] n = ({11'd0, x_in} << d_val) + 23'd1664;
  // wide multiply: 23×25 → 48 bits
  wire [47:0] prod = n * 25'd20642679;
  // floor(n/q) = prod >> 36
  wire [11:0] qdiv = prod[47:36];
  // mask to d bits
  wire [11:0] mask = (12'd1 << d_val) - 12'd1;
  assign y_out = qdiv[10:0] & mask[10:0];
endmodule