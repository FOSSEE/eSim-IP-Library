`timescale 1ns/1ps
// Polynomial add / sub with Barrett reduce to canonical [0, Q).
module pqc_addsub #(
  parameter integer Q    = 3329,
  parameter integer BARV = 20159,
  parameter integer BARS = 26
)(
  input  wire        mode,     // 0 = add, 1 = sub
  input  wire [11:0] a,
  input  wire [11:0] b,
  output wire [11:0] r
);

  wire [13:0] sum;
  assign sum = mode ? ({2'd0, a} + Q - {2'd0, b})   // a - b + Q   in [0, 2Q)
                    : ({2'd0, a} + {2'd0, b});      // a + b       in [0, 2Q)

  pqc_barrett #(.Q(Q), .V(BARV), .SHIFT(BARS))
    u_br (.a_in(sum), .r_out(r));

endmodule