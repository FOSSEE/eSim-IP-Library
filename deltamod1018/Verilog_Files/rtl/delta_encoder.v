`timescale 1ns/1ps

// Supported parameters:
//   STEP_SIZE: 1 <= STEP_SIZE < 256 (fixed 8-bit port width for NgVeri compatibility)
module delta_encoder #(
    parameter STEP_SIZE=4
)(
    input wire clk,
    input wire rst,
    input wire signed [7:0] sample_code,
    output reg dm_bit,
    output reg dm_valid,
    output reg signed [7:0] tx_level
);

    localparam DATA_WIDTH=8;

    localparam signed [DATA_WIDTH-1:0] MAX_LEVEL={1'b0, {(DATA_WIDTH-1){1'b1}}};
    localparam signed [DATA_WIDTH-1:0] MIN_LEVEL={1'b1, {(DATA_WIDTH-1){1'b0}}};
    localparam signed [DATA_WIDTH+1:0] MAX_LEVEL_EXT={3'b000, {(DATA_WIDTH-1){1'b1}}};
    localparam signed [DATA_WIDTH+1:0] MIN_LEVEL_EXT={3'b111, {(DATA_WIDTH-1){1'b0}}};
    localparam signed [DATA_WIDTH+1:0] STEP_EXT={2'b00, STEP_SIZE[DATA_WIDTH-1:0]};

    wire cmp_greater;
    wire signed [DATA_WIDTH+1:0] tx_level_ext;
    wire signed [DATA_WIDTH+1:0] step_signed;
    wire signed [DATA_WIDTH+1:0] next_unclamped;
    reg signed [DATA_WIDTH-1:0] next_tx_level;

    assign cmp_greater=(sample_code>tx_level);
    assign tx_level_ext={{2{tx_level[DATA_WIDTH-1]}}, tx_level};
    assign step_signed=cmp_greater?STEP_EXT: -STEP_EXT;
    assign next_unclamped=tx_level_ext+step_signed;

    always @(*) begin
        if (next_unclamped>MAX_LEVEL_EXT) begin
            next_tx_level=MAX_LEVEL;
        end else if (next_unclamped<MIN_LEVEL_EXT) begin
            next_tx_level=MIN_LEVEL;
        end else begin
            next_tx_level=next_unclamped[DATA_WIDTH-1:0];
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            tx_level<={DATA_WIDTH{1'b0}};
            dm_bit<=1'b0;
            dm_valid<=1'b0;
        end else begin
            tx_level<=next_tx_level;
            dm_bit<=cmp_greater;
            dm_valid<=1'b1;
        end
    end

endmodule
