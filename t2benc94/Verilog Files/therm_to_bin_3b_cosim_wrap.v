`timescale 1ns/1ps
module therm_to_bin_3b_cosim_wrap (
    input  wire       clk,
    input  wire       rst,
    input  wire [6:0] therm,
    output wire [2:0] bin_out,
    output wire       bubble_err
);
    wire w_clk = (clk === 1'bx) ? 1'b1 : clk;
    wire w_rst = (rst === 1'bx) ? 1'b1 : rst;
    wire [6:0] w_t;
    genvar i;
    generate
        for (i = 0; i < 7; i = i + 1) begin : g_fix
            assign w_t[i] = (therm[i] === 1'bx) ? 1'b0 : therm[i];
        end
    endgenerate
    therm_to_bin_3b dut (
        .clk(w_clk), .rst(w_rst), .therm(w_t),
        .bin_out(bin_out), .bubble_err(bubble_err)
    );
endmodule
