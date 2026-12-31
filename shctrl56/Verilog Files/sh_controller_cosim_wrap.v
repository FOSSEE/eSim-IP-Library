`timescale 1ns/1ps
module sh_controller_cosim_wrap (
    input  wire       clk,
    input  wire       rst,
    input  wire       eoc,
    input  wire [1:0] acq_sel,
    output wire       sw_track,
    output wire       sw_hold,
    output wire       soc_adc,
    output wire [2:0] state_out
);
    wire w_clk  = (clk  === 1'bx) ? 1'b1 : clk;
    wire w_rst  = (rst  === 1'bx) ? 1'b1 : rst;
    wire w_eoc  = (eoc  === 1'bx) ? 1'b0 : eoc;
    wire w_a1   = (acq_sel[1] === 1'bx) ? 1'b0 : acq_sel[1];
    wire w_a0   = (acq_sel[0] === 1'bx) ? 1'b0 : acq_sel[0];
    sh_controller dut (
        .clk(w_clk), .rst(w_rst), .eoc(w_eoc), .acq_sel({w_a1, w_a0}),
        .sw_track(sw_track), .sw_hold(sw_hold), .soc_adc(soc_adc), .state_out(state_out)
    );
endmodule
