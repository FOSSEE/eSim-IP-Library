`timescale 1ns/1ps

// =============================================================================
// Module: dpcm_codec_top
// Description: Top-level loopback integration wrapper for DPCM Encoder & Decoder
//              - Instantiates DPCM Encoder and DPCM Decoder
//              - Connects encoded channel (code_out, code_valid) to Decoder
//              - Exposes channel code, valid, and both local (encoder) and
//                remote (decoder) reconstructed samples for verification
// =============================================================================

module dpcm_codec_top #(
    parameter [7:0] INITIAL_PREDICTOR=8'd128,
    parameter integer QUANT_STEP=16
)(
    input wire clk,
    input wire rst,
    input wire sample_valid,
    input wire [7:0] sample_in,
    output wire [3:0] code_out,
    output wire code_valid,
    output wire [7:0] enc_recon_out,
    output wire enc_recon_vld,
    output wire [7:0] dec_recon_out,
    output wire dec_recon_vld
);

    // -------------------------------------------------------------------------
    // DPCM Encoder Instance
    // -------------------------------------------------------------------------
    dpcm_encoder #(
        .INITIAL_PREDICTOR(INITIAL_PREDICTOR),
        .QUANT_STEP(QUANT_STEP)
    ) u_dpcm_encoder (
        .clk(clk),
        .rst(rst),
        .sample_valid(sample_valid),
        .sample_in(sample_in),
        .code_out(code_out),
        .code_valid(code_valid),
        .recon_out(enc_recon_out),
        .recon_vld(enc_recon_vld)
    );

    // -------------------------------------------------------------------------
    // DPCM Decoder Instance (Loopback from Encoder)
    // -------------------------------------------------------------------------
    dpcm_decoder #(
        .INITIAL_PREDICTOR(INITIAL_PREDICTOR),
        .QUANT_STEP(QUANT_STEP)
    ) u_dpcm_decoder (
        .clk(clk),
        .rst(rst),
        .code_valid(code_valid),
        .code_in(code_out),
        .recon_out(dec_recon_out),
        .recon_vld(dec_recon_vld)
    );

endmodule
