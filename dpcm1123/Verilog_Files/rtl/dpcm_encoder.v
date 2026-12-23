`timescale 1ns/1ps

// =============================================================================
// Module: dpcm_encoder
// Description: First-order Differential Pulse Code Modulation (DPCM) Encoder
//              - Input: 8-bit unsigned sample (0 to 255)
//              - Encoded output: 4-bit signed two's complement (-8 to +7)
//              - Step size: 16 (uniform fixed-step quantization)
//              - Initial predictor value: 128
//              - Reconstructed sample: 8-bit unsigned saturated to [0, 255]
//              - Predictor updates using locally reconstructed sample
//              - Synchronous active-high reset, 1-cycle processing latency
// =============================================================================

module dpcm_encoder #(
    parameter [7:0] INITIAL_PREDICTOR=8'd128,
    parameter integer QUANT_STEP=16
)(
    input wire clk,
    input wire rst,
    input wire sample_valid,
    input wire [7:0] sample_in,
    output reg [3:0] code_out,
    output reg code_valid,
    output reg [7:0] recon_out,
    output reg recon_vld
);

    // Internal state: predictor register holding previous reconstructed sample
    reg [7:0] predictor;

    // -------------------------------------------------------------------------
    // Step 1 & 2: Error Calculation
    // Prediction = predictor (previous reconstructed sample)
    // Error = Input_Sample - Prediction
    // Input is unsigned [7:0] (0 to 255), predictor is unsigned [7:0] (0 to 255).
    // The difference spans -255 to +255, requiring a 10-bit signed representation.
    // -------------------------------------------------------------------------
    wire signed [9:0] sample_ext=$signed({2'b00, sample_in});
    wire signed [9:0] pred_ext=$signed({2'b00, predictor});
    wire signed [9:0] error=sample_ext-pred_ext;

    // -------------------------------------------------------------------------
    // Step 3: Uniform Quantization with Step Size 16
    // Quantized_Error = Error >>> 4 (arithmetic right shift preserves sign)
    // -------------------------------------------------------------------------
    wire signed [9:0] error_div16=error>>>4;

    // -------------------------------------------------------------------------
    // Step 4 & 5: Saturation to 4-bit Signed Range [-8, +7]
    // 4-bit two's complement can represent integers from -8 (4'b1000) to +7 (4'b0111).
    // -------------------------------------------------------------------------
    reg signed [3:0] quant_saturated;
    always @(*) begin
        if (error_div16>10'sd7) begin
            quant_saturated=4'sd7;
        end else if (error_div16<-10'sd8) begin
            quant_saturated=-4'sd8;
        end else begin
            quant_saturated=error_div16[3:0];
        end
    end

    // -------------------------------------------------------------------------
    // Step 6: Local Reconstruction
    // Reconstructed_Sample = Prediction + Quantized_Error * 16
    // Quantized error [-8, +7] * 16 yields scaled delta [-128, +112].
    // Adding to prediction [0, 255] yields unclamped range [-128, +367].
    // -------------------------------------------------------------------------
    wire signed [9:0] quant_ext={{6{quant_saturated[3]}}, quant_saturated};
    wire signed [9:0] quant_scaled=quant_ext<<<4; // Multiply by 16
    wire signed [9:0] recon_unclamped=pred_ext+quant_scaled;

    // -------------------------------------------------------------------------
    // Step 7: Saturate Reconstructed Sample to [0, 255]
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
    // Step 8: Sequential Predictor and Output Registers
    // Synchronous active-high reset initializes predictor and outputs.
    // Predictor and data outputs update strictly on valid input cycles.
    // Clean 1-cycle valid pulses are generated; outputs hold when invalid.
    // -------------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst) begin
            predictor<=INITIAL_PREDICTOR;
            code_out<=4'sd0;
            code_valid<=1'b0;
            recon_out<=INITIAL_PREDICTOR;
            recon_vld<=1'b0;
        end else if (sample_valid) begin
            predictor<=recon_saturated;
            code_out<=quant_saturated;
            code_valid<=1'b1;
            recon_out<=recon_saturated;
            recon_vld<=1'b1;
        end else begin
            code_valid<=1'b0;
            recon_vld<=1'b0;
            // Hold code_out and recon_out
        end
    end

endmodule
