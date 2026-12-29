`timescale 1ns/1ps
module adc_intf_cal_cosim_wrap (
    input  wire       clk,
    input  wire       rst,
    input  wire       adc_valid,
    input  wire       cal_mode,
    input  wire       cal_pt,
    input  wire [7:0] raw_code,
    output wire [7:0] cal_code,
    output wire       cal_valid,
    output wire       cal_done,
    output wire [7:0] offset_reg,
    output wire [8:0] gain_q8
);
    wire w_clk  = (clk       === 1'bx) ? 1'b1 : clk;
    wire w_rst  = (rst       === 1'bx) ? 1'b1 : rst;
    wire w_val  = (adc_valid === 1'bx) ? 1'b0 : adc_valid;
    wire w_mode = (cal_mode  === 1'bx) ? 1'b0 : cal_mode;
    wire w_pt   = (cal_pt    === 1'bx) ? 1'b0 : cal_pt;
    wire [7:0] w_raw;
    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : g_r
            assign w_raw[i] = (raw_code[i] === 1'bx) ? 1'b0 : raw_code[i];
        end
    endgenerate
    adc_intf_cal dut (
        .clk(w_clk), .rst(w_rst), .adc_valid(w_val),
        .cal_mode(w_mode), .cal_pt(w_pt), .raw_code(w_raw),
        .cal_code(cal_code), .cal_valid(cal_valid), .cal_done(cal_done),
        .offset_reg(offset_reg), .gain_q8(gain_q8)
    );
endmodule
