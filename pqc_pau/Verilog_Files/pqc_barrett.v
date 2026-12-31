`timescale 1ns/1ps
// Barrett reduce, canonical output [0, Q).  Domain: 0 <= a_in < 2Q.
module pqc_barrett #(
  parameter integer Q     = 3329,
  parameter integer V     = 20159,
  parameter integer SHIFT = 26
)(
  input  wire [13:0] a_in,
  output wire [11:0] r_out
);

  wire [31:0] prod;
  wire [31:0] t;
  wire [13:0] tq;
  wire signed [15:0] diff;
  wire        [15:0] fixed;

  assign prod  = V * a_in;
  assign t     = (prod + (32'd1 << (SHIFT-1))) >> SHIFT;  // rounded quotient
  assign tq    = t[13:0] * Q;
  assign diff  = $signed({2'b00, a_in}) - $signed({2'b00, tq});
  assign fixed = diff[15] ? (diff + Q) : diff;             // wrap into [0, Q)
  assign r_out = fixed[11:0];

endmodule