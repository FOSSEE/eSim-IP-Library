`timescale 1ns/1ps
module dpd_loop_filter_cosim_wrap (
    input  wire       clk_sys,
    input  wire       rst,
    input  wire       clk_ref,
    input  wire       clk_fb,
    output wire       up,
    output wire       dn,
    output wire [7:0] ctrl_word,
    output wire [7:0] phase_err_mag,
    output wire       phase_err_neg,
    output wire       locked
);
    wire w_clk = (clk_sys === 1'bx) ? 1'b1 : clk_sys;
    wire w_rst = (rst     === 1'bx) ? 1'b1 : rst;
    wire w_ref = (clk_ref === 1'bx) ? 1'b0 : clk_ref;
    wire w_fb  = (clk_fb  === 1'bx) ? 1'b0 : clk_fb;
    dpd_loop_filter dut (
        .clk_sys(w_clk), .rst(w_rst), .clk_ref(w_ref), .clk_fb(w_fb),
        .up(up), .dn(dn), .ctrl_word(ctrl_word),
        .phase_err_mag(phase_err_mag), .phase_err_neg(phase_err_neg), .locked(locked)
    );
endmodule
