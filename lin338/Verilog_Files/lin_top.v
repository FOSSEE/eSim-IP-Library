`timescale 1ns / 1ps

module lin_top #(
    parameter CLKS_PER_BIT=16
) (
    input wire clk,
    input wire reset,
    input wire start,

    // External visibility for monitoring
    output wire lin_bus,
    output wire [31:0] response_data,
    output wire response_valid,
    output wire checksum_error,
    output wire busy,
    output wire master_drive_low,
    output wire slave_drive_low
);

    // Shared LIN Bus implementation (Digital NOR abstraction)
    // 0 = Dominant (Pulled low by either master or slave)
    // 1 = Recessive (Idle high)
    assign lin_bus=~(master_drive_low|slave_drive_low);

    // LIN Master Instantiation
    lin_master #(
        .CLKS_PER_BIT (CLKS_PER_BIT)
    ) master_inst (
        .clk (clk),
        .reset (reset),
        .start (start),
        .lin_bus (lin_bus),
        .master_drive_low (master_drive_low),
        .response_data (response_data),
        .response_valid (response_valid),
        .checksum_error (checksum_error),
        .busy (busy)
    );

    // LIN Slave Instantiation
    lin_slave #(
        .CLKS_PER_BIT (CLKS_PER_BIT)
    ) slave_inst (
        .clk (clk),
        .reset (reset),
        .lin_bus (lin_bus),
        .slave_drive_low (slave_drive_low)
    );

endmodule
