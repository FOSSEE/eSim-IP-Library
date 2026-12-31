`timescale 1ns/1ps
module fll_controller_cosim_wrap (
    input  wire       clk_sys,
    input  wire       rst,
    input  wire       osc_in,
    input  wire [4:0] target_cnt,
    output wire       gate_en,
    output wire [4:0] meas_cnt,
    output wire [7:0] ctrl_code,
    output wire       err_neg,
    output wire [4:0] err_mag,
    output wire       locked
);
    wire w_clk = (clk_sys === 1'bx) ? 1'b1 : clk_sys;
    wire w_rst = (rst     === 1'bx) ? 1'b1 : rst;
    wire w_osc = (osc_in  === 1'bx) ? 1'b0 : osc_in;
    wire [4:0] w_tgt;
    genvar i;
    generate
        for (i = 0; i < 5; i = i + 1) begin : g_t
            assign w_tgt[i] = (target_cnt[i] === 1'bx) ? 1'b0 : target_cnt[i];
        end
    endgenerate
    fll_controller dut (
        .clk_sys(w_clk), .rst(w_rst), .osc_in(w_osc), .target_cnt(w_tgt),
        .gate_en(gate_en), .meas_cnt(meas_cnt), .ctrl_code(ctrl_code),
        .err_neg(err_neg), .err_mag(err_mag), .locked(locked)
    );
endmodule
