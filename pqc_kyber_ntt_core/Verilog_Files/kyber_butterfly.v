`timescale 1ns/1ps
`include "kyber_ntt_pkg.vh"

module kyber_butterfly (
    input  wire [11:0] a,
    input  wire [11:0] b,
    input  wire [11:0] zeta,
    input  wire        inv,         
    output wire [11:0] a_out,
    output wire [11:0] b_out
);
    // ---------- CT (forward) ----------
    wire [11:0] t_ct    = mont_mul(zeta, b);
    wire [11:0] ct_a    = add_mod(a, t_ct);
    wire [11:0] ct_b    = sub_mod(a, t_ct);

    // ---------- GS (inverse) ----------
    wire [11:0] gs_a    = add_mod(a, b);
    wire [11:0] b_minus = sub_mod(b, a);
    wire [11:0] gs_b    = mont_mul(zeta, b_minus);

    assign a_out = inv ? gs_a : ct_a;
    assign b_out = inv ? gs_b : ct_b;
endmodule