`timescale 1ns/1ps

// Top-level loopback system:
// SENT transmitter -> one SENT wire -> SENT receiver
module sent2_top #(
    parameter integer TICK_CLKS = 10
)(
    input  wire        clk,
    input  wire        reset,
    input  wire [3:0]  status_in,
    input  wire [23:0] sensor_data_in,

    output wire        sent_line,
    output wire [3:0]  decoded_status,
    output wire [23:0] decoded_data,
    output wire [3:0]  transmitted_crc,
    output wire [3:0]  received_crc,
    output wire        data_valid,
    output wire        crc_ok,
    output wire        timing_error,
    output wire        sync_detected
);

    wire frame_active;
    wire [15:0] measured_ticks_debug;

    sent2_tx #(
        .TICK_CLKS(TICK_CLKS)
    ) u_tx (
        .clk(clk),
        .reset(reset),
        .status_in(status_in),
        .data_in(sensor_data_in),
        .sent_line(sent_line),
        .frame_active(frame_active),
        .crc_debug(transmitted_crc)
    );

    sent2_rx #(
        .TICK_CLKS(TICK_CLKS)
    ) u_rx (
        .clk(clk),
        .reset(reset),
        .sent_line(sent_line),
        .status_out(decoded_status),
        .data_out(decoded_data),
        .crc_received(received_crc),
        .data_valid(data_valid),
        .crc_ok(crc_ok),
        .timing_error(timing_error),
        .sync_detected(sync_detected),
        .measured_ticks_debug(measured_ticks_debug)
    );

endmodule
