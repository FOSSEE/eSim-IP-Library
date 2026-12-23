`timescale 1ns/1ps

// =============================================================================
// Module: dpcm_decoder
// Description: First-order Differential Pulse Code Modulation (DPCM) Decoder
//              - Input: 4-bit signed two's complement code (-8 to +7)
//              - Step size: 16 (uniform fixed-step reconstruction)
//              - Initial predictor value: 128
//              - Reconstructed output: 8-bit unsigned saturated to [0, 255]
//              - Predictor updates using newly reconstructed sample
//              - Synchronous active-high reset, 1-cycle processing latency
// =============================================================================

module dpcm_decoder #(
    parameter [7:0] INITIAL_PREDICTOR=8'd128,
    parameter integer QUANT_STEP=16
)(
    input wire clk,
    input wire rst,
    input wire code_valid,
    input wire [3:0] code_in,
    output reg [7:0] recon_out,
    output reg recon_vld
);

    // Internal state: predictor register holding previous reconstructed sample
    reg [7:0] predictor;

    // -------------------------------------------------------------------------
    // Step 1 & 2: Interpret 4-bit input as signed two's complement value
    // Sign-extend to 10 bits for headroom in arithmetic operations.
    // -------------------------------------------------------------------------
    wire signed [3:0] code_signed=code_in;
    wire signed [9:0] code_ext={{6{code_signed[3]}}, code_signed};

    // -------------------------------------------------------------------------
    // Step 3 & 4: Multiply by step size 16 and add to predictor
    // Quantized step: [-8, +7] * 16 yields [-128, +112].
    // Adding to prediction [0, 255] yields unclamped range [-128, +367].
    // -------------------------------------------------------------------------
    wire signed [9:0] quant_scaled=code_ext<<<4; // Multiply by 16
    wire signed [9:0] pred_ext=$signed({2'b00, predictor});
    wire signed [9:0] recon_unclamped=pred_ext+quant_scaled;

    // -------------------------------------------------------------------------
    // Step 5: Saturate reconstructed sample to [0, 255]
    // -------------------------------------------------------------------------
    reg [7:0] recon_saturated;
    always @(*) begin
        if (recon_unclamped<10'sd0) begin
            recon_saturated=8'd0;
        end else if (recon_unclamped>10'sd255) begin
            recon_saturated=8'd255;
        end else begin
            recon_saturated=recon_unclamped[7:0];
        end
    end

    // -------------------------------------------------------------------------
    // Step 6: Sequential Predictor and Output Registers
    // Synchronous active-high reset initializes predictor and outputs.
    // Predictor and data outputs update strictly on valid input cycles.
    // Clean 1-cycle valid pulses are generated; outputs hold when invalid.
    // -------------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst) begin
            predictor<=INITIAL_PREDICTOR;
            recon_out<=INITIAL_PREDICTOR;
            recon_vld<=1'b0;
        end else if (code_valid) begin
            predictor<=recon_saturated;
            recon_out<=recon_saturated;
            recon_vld<=1'b1;
        end else begin
            recon_vld<=1'b0;
            // Hold recon_out
        end
    end

endmodule
