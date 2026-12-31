`timescale 1ns/1ps
`include "pqc_pkg.vh"

// Kyber basemul (single 2-coeff base-case):
//   r0 = mont(mont(a1*b1) * zeta) + mont(a0*b0)
//   r1 = mont(a0*b1) + mont(a1*b0)
// Inputs a0,a1,b0,b1 unsigned [0,Q); zeta signed int16 in Montgomery form.
module pqc_basemul #(
  parameter integer Q    = `PQC_Q,
  parameter integer QINV = `PQC_QINV
)(
  input  wire        [11:0] a0, a1, b0, b1,
  input  wire signed [15:0] zeta,
  output wire        [11:0] r0, r1
);
  // product primitives
  wire signed [24:0] p_a1b1 = $signed({13'd0, a1 * b1});
  wire signed [24:0] p_a0b0 = $signed({13'd0, a0 * b0});
  wire signed [24:0] p_a0b1 = $signed({13'd0, a0 * b1});
  wire signed [24:0] p_a1b0 = $signed({13'd0, a1 * b0});

  wire [11:0] m_a1b1, m_a0b0, m_a0b1, m_a1b0, m_z;

  pqc_mont_reduce #(.Q(Q), .QINV(QINV), .W_IN(25))
    u1 (.a_in(p_a1b1), .r_out(m_a1b1));
  pqc_mont_reduce #(.Q(Q), .QINV(QINV), .W_IN(25))
    u2 (.a_in(p_a0b0), .r_out(m_a0b0));
  pqc_mont_reduce #(.Q(Q), .QINV(QINV), .W_IN(25))
    u3 (.a_in(p_a0b1), .r_out(m_a0b1));
  pqc_mont_reduce #(.Q(Q), .QINV(QINV), .W_IN(25))
    u4 (.a_in(p_a1b0), .r_out(m_a1b0));

  // mont(m_a1b1 * zeta) : multiply m_a1b1 ([0,Q)) by signed zeta
  wire signed [27:0] p_zeta = $signed({1'b0, m_a1b1}) * zeta; // 13×16 → 28 signed
  pqc_mont_reduce #(.Q(Q), .QINV(QINV), .W_IN(28))
    u5 (.a_in(p_zeta), .r_out(m_z));

  // pairwise adds + Barrett
  pqc_addsub #(.Q(Q)) u6 (.mode(1'b0), .a(m_z),   .b(m_a0b0), .r(r0));
  pqc_addsub #(.Q(Q)) u7 (.mode(1'b0), .a(m_a0b1), .b(m_a1b0), .r(r1));
endmodule