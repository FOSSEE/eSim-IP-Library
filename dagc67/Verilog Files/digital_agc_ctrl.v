`timescale 1ns/1ps
// Digital Automatic Gain Control (AGC) Controller RTL
// Uses 4-bit quantized envelope code (env_code) from analog rectifier/ADC.
// Target window: [7..10] (~0.9V..1.15V). Fast attack on overload, slower decay.
module digital_agc_ctrl (
    input  wire       clk,
    input  wire       rst,
    input  wire [3:0] env_code,
    output reg  [3:0] gain_code,
    output reg        locked,
    output reg        attack,
    output reg        decay
);
    localparam [3:0] TARGET_LOW  = 4'd7;
    localparam [3:0] TARGET_HIGH = 4'd10;
    localparam [3:0] OVLD_THRESH = 4'd13;

    reg [1:0] decay_cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            gain_code <= 4'd4;
            locked    <= 1'b0;
            attack    <= 1'b0;
            decay     <= 1'b0;
            decay_cnt <= 2'd0;
        end else begin
            attack <= 1'b0;
            decay  <= 1'b0;
            if (env_code >= OVLD_THRESH) begin
                // Fast attack: step gain down immediately by 2 (saturated at 0)
                locked    <= 1'b0;
                attack    <= 1'b1;
                decay_cnt <= 2'd0;
                gain_code <= (gain_code >= 4'd2) ? (gain_code - 4'd2) : 4'd0;
            end else if (env_code > TARGET_HIGH) begin
                // Moderate attack: step down by 1
                locked    <= 1'b0;
                attack    <= 1'b1;
                decay_cnt <= 2'd0;
                if (gain_code > 4'd0)
                    gain_code <= gain_code - 4'd1;
            end else if (env_code < TARGET_LOW) begin
                // Slower decay/recovery: wait 1 cycle between steps up
                locked <= 1'b0;
                if (decay_cnt == 2'd0) begin
                    decay     <= 1'b1;
                    decay_cnt <= 2'd1;
                    if (gain_code < 4'd15)
                        gain_code <= gain_code + 4'd1;
                end else begin
                    decay_cnt <= decay_cnt - 2'd1;
                end
            end else begin
                // Envelope within target dead-zone window
                locked    <= 1'b1;
                decay_cnt <= 2'd0;
            end
        end
    end
endmodule
