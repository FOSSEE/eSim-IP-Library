//------------------------------------------------------------------------------
// Module      : tpg_64bit
// Description : Fixed 64-bit top-level wrapper for configurable_test_pattern_generator
//               for eSim / NgVeri integration.
// Dependency  : RTL Sources/configurable_test_pattern_generator.v
//------------------------------------------------------------------------------

`timescale 1ns / 1ps

module tpg_64bit(
    input wire clk,
    input wire reset,
    input wire start,
    input wire case_done,
    output wire [63:0] data_out,
    output wire [2:0] pattern_id,
    output wire data_valid,
    output wire busy,
    output wire all_done
);

    configurable_test_pattern_generator #(
        .DATA_WIDTH(64)
    ) u_tpg(
        .clk(clk),
        .reset(reset),
        .start(start),
        .case_done(case_done),
        .data_out(data_out),
        .pattern_id(pattern_id),
        .data_valid(data_valid),
        .busy(busy),
        .all_done(all_done)
    );

endmodule
