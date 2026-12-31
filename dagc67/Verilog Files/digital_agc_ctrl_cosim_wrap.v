`timescale 1ns/1ps
module digital_agc_ctrl_cosim_wrap (
    input  wire       clk,
    input  wire       rst,
    input  wire [3:0] env_code,
    output wire [3:0] gain_code,
    output wire       locked,
    output wire       attack,
    output wire       decay
);
    wire w_clk = (clk === 1'bx) ? 1'b1 : clk;
    wire w_rst = (rst === 1'bx) ? 1'b1 : rst;
    wire [3:0] w_env;
    assign w_env[3] = (env_code[3] === 1'bx) ? 1'b0 : env_code[3];
    assign w_env[2] = (env_code[2] === 1'bx) ? 1'b0 : env_code[2];
    assign w_env[1] = (env_code[1] === 1'bx) ? 1'b0 : env_code[1];
    assign w_env[0] = (env_code[0] === 1'bx) ? 1'b0 : env_code[0];
    digital_agc_ctrl dut (
        .clk(w_clk), .rst(w_rst), .env_code(w_env),
        .gain_code(gain_code), .locked(locked), .attack(attack), .decay(decay)
    );
endmodule
