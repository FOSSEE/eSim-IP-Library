`timescale 1ns/1ps
`include "pqc_pkg.vh"

// Point-wise multiply:  r = mont_reduce(a * b)
module pqc_pwm (
  input  wire [11:0] a,
  input  wire [11:0] b,
  output wire [11:0] r
);
  wire [23:0] p = a * b;
  pqc_mont_reduce #(.Q(`PQC_Q), .QINV(`PQC_QINV))
    u_mr (.a_in(p), .r_out(r));
endmodule