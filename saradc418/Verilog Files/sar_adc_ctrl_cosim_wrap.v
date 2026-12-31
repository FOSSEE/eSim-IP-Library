`timescale 1ns/1ps
module sar_adc_ctrl_cosim_wrap (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire       comp,
    output wire       sample_en,
    output wire       eoc,
    output wire [7:0] dac_code,
    output wire [7:0] dout
);
    wire w_clk   = (clk   === 1'bx) ? 1'b1 : clk;
    wire w_rst   = (rst   === 1'bx) ? 1'b1 : rst;
    wire w_start = (start === 1'bx) ? 1'b0 : start;
    wire w_comp  = (comp  === 1'bx) ? 1'b0 : comp;
    sar_adc_ctrl dut (
        .clk(w_clk), .rst(w_rst), .start(w_start), .comp(w_comp),
        .sample_en(sample_en), .eoc(eoc), .dac_code(dac_code), .dout(dout)
    );
endmodule
