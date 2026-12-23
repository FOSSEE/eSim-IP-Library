`timescale 1ns/1ps

// Supported parameters:
//   STEP_SIZE: 1 <= STEP_SIZE < 256 (fixed 8-bit port width for NgVeri compatibility)
module delta_codec_top #(
    parameter STEP_SIZE=4
)(
    input wire clk,
    input wire rst,
    input wire signed [7:0] sample_code,
    output wire dm_bit,
    output wire dm_valid,
    output wire signed [7:0] tx_level,
    output wire signed [7:0] rx_level
);

    delta_encoder #(
        .STEP_SIZE(STEP_SIZE)
    ) u_delta_encoder(
        .clk(clk),
        .rst(rst),
        .sample_code(sample_code),
        .dm_bit(dm_bit),
        .dm_valid(dm_valid),
        .tx_level(tx_level)
    );

    delta_decoder #(
        .STEP_SIZE(STEP_SIZE)
    ) u_delta_decoder(
        .clk(clk),
        .rst(rst),
        .dm_bit(dm_bit),
        .dm_valid(dm_valid),
        .rx_level(rx_level)
    );

endmodule
