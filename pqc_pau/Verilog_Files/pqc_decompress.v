`timescale 1ns/1ps
`include "pqc_pkg.vh"

// FIPS-203 Decompress_d:
//   x = floor((y * q + 2^(d-1)) / 2^d)
module pqc_decompress (
  input  wire [10:0] y_in,
  input  wire [1:0]  d_sel,
  output wire [11:0] x_out
);
  reg [3:0] d_val;
  always @(*) case (d_sel)
    2'd0: d_val = 4'd4;
    2'd1: d_val = 4'd10;
    2'd2: d_val = 4'd11;
    default: d_val = 4'd10;
  endcase

  wire [22:0] prod  = {12'd0, y_in} * 12'd3329;                 // y*q <= 2^23
  wire [22:0] round = 23'd1 << (d_val - 4'd1);                  // 2^(d-1)
  wire [22:0] sum   = prod + round;
  assign x_out = sum >> d_val;
endmodule