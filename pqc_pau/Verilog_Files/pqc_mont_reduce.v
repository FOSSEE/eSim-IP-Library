`timescale 1ns/1ps
`include "pqc_pkg.vh"

// Montgomery reduction: r = a * 2^-16 mod Q, output canonical [0, Q)
// Domain: 0 <= a_in < Q^2  (product of two 12-bit coeffs)
module pqc_mont_reduce #(
  parameter integer Q    = `PQC_Q,
  parameter integer QINV = `PQC_QINV
)(
  input  wire [23:0] a_in,
  output wire [11:0] r_out
);
  wire [15:0] m16;
  wire [27:0] mq;
  wire signed [31:0] s;
  wire signed [15:0] r_s;
  wire signed [16:0] r_wide;
  wire        [16:0] r_fix;

  assign m16 = a_in[15:0] * QINV[15:0];
  assign mq  = m16 * Q;

  // 32-bit signed difference; mathematically a multiple of 2^16
  assign s   = $signed({8'd0, a_in}) - $signed({4'd0, mq});
  assign r_s = s[31:16];

  // canonicalize into [0, Q)
  assign r_wide = {r_s[15], r_s};
  assign r_fix  = r_wide[16] ? (r_wide + Q) : r_wide;
  assign r_out  = r_fix[11:0];
endmodule