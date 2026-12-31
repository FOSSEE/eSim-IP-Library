`timescale 1ns/1ps

// =============================================================================
// Module: arinc429_top
// Description: Top-level ARINC 429 Transceiver IP combining Transmitter and
//              Receiver with configurable bit rates (100 kbps / 12.5 kbps)
//              and digital loopback mode for standalone verification.
// =============================================================================

module arinc429_top #(
    parameter CLK_FREQ_HZ=1_000_000 // 1 MHz reference clock default
)(
    input wire clk,
    input wire rst_n,
    input wire rate_sel, // 0: 100 kbps, 1: 12.5 kbps
    input wire loopback_en, // 1: Internal digital loopback, 0: External pins

    // Transmitter Interface
    input wire tx_start,
    input wire [7:0] tx_label,
    input wire [1:0] tx_sdi,
    input wire [18:0] tx_data,
    input wire [1:0] tx_ssm,
    output wire tx_pos,
    output wire tx_neg,
    output wire tx_busy,
    output wire tx_done,

    // Receiver Physical Interface (from external analog receiver / comparators)
    input wire rx_pos_ext,
    input wire rx_neg_ext,

    // Receiver Decoded Interface
    output wire [7:0] rx_label,
    output wire [1:0] rx_sdi,
    output wire [18:0] rx_data,
    output wire [1:0] rx_ssm,
    output wire [31:0] rx_word,
    output wire rx_valid,
    output wire parity_error,
    output wire frame_error
);

    // Internal loopback multiplexing
    wire rx_pos_mux=loopback_en?tx_pos:rx_pos_ext;
    wire rx_neg_mux=loopback_en?tx_neg:rx_neg_ext;

    // Instantiate ARINC 429 Transmitter
    arinc429_tx #(
        .CLK_FREQ_HZ(CLK_FREQ_HZ)
    ) u_tx(
        .clk(clk),
        .rst_n(rst_n),
        .rate_sel(rate_sel),
        .tx_start(tx_start),
        .tx_label(tx_label),
        .tx_sdi(tx_sdi),
        .tx_data(tx_data),
        .tx_ssm(tx_ssm),
        .tx_pos(tx_pos),
        .tx_neg(tx_neg),
        .tx_busy(tx_busy),
        .tx_done(tx_done)
    );

    // Instantiate ARINC 429 Receiver
    arinc429_rx #(
        .CLK_FREQ_HZ(CLK_FREQ_HZ)
    ) u_rx(
        .clk(clk),
        .rst_n(rst_n),
        .rate_sel(rate_sel),
        .rx_pos(rx_pos_mux),
        .rx_neg(rx_neg_mux),
        .rx_label(rx_label),
        .rx_sdi(rx_sdi),
        .rx_data(rx_data),
        .rx_ssm(rx_ssm),
        .rx_word(rx_word),
        .rx_valid(rx_valid),
        .parity_error(parity_error),
        .frame_error(frame_error)
    );

endmodule
