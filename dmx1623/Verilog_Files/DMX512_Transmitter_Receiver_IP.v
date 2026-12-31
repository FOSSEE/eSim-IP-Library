`timescale 1ns/1ps

module DMX512_Transmitter_Receiver_IP #(
    parameter integer CLK_HZ=50_000_000,
    parameter integer BAUD_RATE=250_000,
    parameter integer NUM_CHANNELS=8,
    parameter integer TX_BREAK_US=100,
    parameter integer TX_MAB_US=12,
    parameter integer RX_MIN_BREAK_US=88,
    parameter integer RX_MIN_MAB_US=8
)(
    input wire clk,
    input wire reset,

    input wire tx_start,
    input wire tx_wr_en,
    input wire [2:0] tx_data_addr,
    input wire [7:0] tx_data_in,
    output wire tx_serial,
    output wire tx_busy,
    output wire tx_done,

    input wire rx_serial,
    output wire [7:0] rx_data,
    output wire [7:0] rx_channel_index,
    output wire rx_data_valid,
    output wire rx_frame_valid,
    output wire rx_break_detected,
    output wire rx_error
);

    dmx512_tx #(
        .CLK_HZ(CLK_HZ),
        .BAUD_RATE(BAUD_RATE),
        .BREAK_US(TX_BREAK_US),
        .MAB_US(TX_MAB_US),
        .NUM_CHANNELS(NUM_CHANNELS)
    ) u_dmx512_tx (
        .clk(clk),
        .reset(reset),
        .tx_start(tx_start),
        .wr_en(tx_wr_en),
        .data_addr(tx_data_addr),
        .data_in(tx_data_in),
        .tx_serial(tx_serial),
        .tx_busy(tx_busy),
        .tx_done(tx_done)
    );

    dmx512_rx #(
        .CLK_HZ(CLK_HZ),
        .BAUD_RATE(BAUD_RATE),
        .NUM_CHANNELS(NUM_CHANNELS),
        .RX_MIN_BREAK_US(RX_MIN_BREAK_US),
        .RX_MIN_MAB_US(RX_MIN_MAB_US)
    ) u_dmx512_rx (
        .clk(clk),
        .reset(reset),
        .rx_serial(rx_serial),
        .rx_data(rx_data),
        .rx_channel_index(rx_channel_index),
        .rx_data_valid(rx_data_valid),
        .rx_frame_valid(rx_frame_valid),
        .rx_break_detected(rx_break_detected),
        .rx_error(rx_error)
    );

endmodule
