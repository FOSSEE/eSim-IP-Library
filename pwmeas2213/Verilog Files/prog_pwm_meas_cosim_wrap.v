`timescale 1ns/1ps
module prog_pwm_meas_cosim_wrap (
    input  wire       clk,
    input  wire       rst,
    input  wire       pwm_in,
    input  wire       pol_sel,
    input  wire [1:0] presc_sel,
    input  wire [7:0] min_thresh,
    input  wire [7:0] max_thresh,
    output wire       pwm_filt,
    output wire       measuring,
    output wire [7:0] pulse_width,
    output wire       meas_valid,
    output wire       glitch_rej,
    output wire       range_alarm
);
    wire w_clk = (clk === 1'bx) ? 1'b1 : clk;
    wire w_rst = (rst === 1'bx) ? 1'b1 : rst;
    wire w_pwm = (pwm_in === 1'bx) ? 1'b0 : pwm_in;
    wire w_pol = (pol_sel === 1'bx) ? 1'b0 : pol_sel;
    wire w_p1  = (presc_sel[1] === 1'bx) ? 1'b0 : presc_sel[1];
    wire w_p0  = (presc_sel[0] === 1'bx) ? 1'b0 : presc_sel[0];
    wire [7:0] w_min, w_max;
    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : g_th
            assign w_min[i] = (min_thresh[i] === 1'bx) ? 1'b0 : min_thresh[i];
            assign w_max[i] = (max_thresh[i] === 1'bx) ? 1'b0 : max_thresh[i];
        end
    endgenerate
    prog_pwm_meas dut (
        .clk(w_clk), .rst(w_rst), .pwm_in(w_pwm), .pol_sel(w_pol),
        .presc_sel({w_p1, w_p0}), .min_thresh(w_min), .max_thresh(w_max),
        .pwm_filt(pwm_filt), .measuring(measuring), .pulse_width(pulse_width),
        .meas_valid(meas_valid), .glitch_rej(glitch_rej), .range_alarm(range_alarm)
    );
endmodule
