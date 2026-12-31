//------------------------------------------------------------------------------
// Module      : configurable_test_pattern_generator
// Description : Parameterized, synthesizable Verilog-2001 test-pattern
//               generator IP controlled by a synchronous clock-based completion
//               handshake. Supplies five deterministic vectors in sequence:
//                 0: All zeros
//                 1: All ones
//                 2: Alternating bits (1010...)
//                 3: Custom even-digit pattern (default repeating 0246)
//                 4: Custom odd-digit pattern  (default repeating 1357)
//------------------------------------------------------------------------------

`timescale 1ns / 1ps

module configurable_test_pattern_generator #(
    parameter DATA_WIDTH=16,
    parameter [63:0] CUSTOM_PATTERN_4=64'h0246024602460246,
    parameter [63:0] CUSTOM_PATTERN_5=64'h1357135713571357
) (
    input wire clk,
    input wire reset,
    input wire start,
    input wire case_done,
    output reg [DATA_WIDTH-1:0] data_out,
    output reg [2:0] pattern_id,
    output reg data_valid,
    output reg busy,
    output reg all_done
);

    //--------------------------------------------------------------------------
    // Internal 64-bit fixed base patterns and pattern identifiers
    //--------------------------------------------------------------------------
    localparam [63:0] PATTERN_ALL_ZEROS=64'h0000000000000000;
    localparam [63:0] PATTERN_ALL_ONES=64'hFFFFFFFFFFFFFFFF;
    localparam [63:0] PATTERN_ALTERNATING=64'hAAAAAAAAAAAAAAAA;

    localparam [2:0]
        PAT_ID_ZEROS=3'd0,
        PAT_ID_ONES=3'd1,
        PAT_ID_ALT=3'd2,
        PAT_ID_CUSTOM_4=3'd3,
        PAT_ID_CUSTOM_5=3'd4,
        PAT_ID_LAST=3'd4;

    //--------------------------------------------------------------------------
    // FSM state encoding
    //--------------------------------------------------------------------------
    localparam [1:0]
        ST_IDLE=2'd0,
        ST_WAIT_DONE=2'd1,
        ST_WAIT_RELEASE=2'd2,
        ST_DONE=2'd3;

    reg [1:0] state;
    reg [2:0] next_pattern_id;
    reg [DATA_WIDTH-1:0] next_pattern_data;

    //--------------------------------------------------------------------------
    // Combinational pattern-selection logic
    //--------------------------------------------------------------------------
    always @(*) begin
        if ((state==ST_IDLE)||(state==ST_DONE)) begin
            next_pattern_id=PAT_ID_ZEROS;
        end else if (pattern_id<PAT_ID_LAST) begin
            next_pattern_id=pattern_id+3'd1;
        end else begin
            next_pattern_id=PAT_ID_LAST;
        end

        case (next_pattern_id)
            PAT_ID_ZEROS: next_pattern_data=PATTERN_ALL_ZEROS[DATA_WIDTH-1:0];
            PAT_ID_ONES: next_pattern_data=PATTERN_ALL_ONES[DATA_WIDTH-1:0];
            PAT_ID_ALT: next_pattern_data=PATTERN_ALTERNATING[DATA_WIDTH-1:0];
            PAT_ID_CUSTOM_4: next_pattern_data=CUSTOM_PATTERN_4[DATA_WIDTH-1:0];
            PAT_ID_CUSTOM_5: next_pattern_data=CUSTOM_PATTERN_5[DATA_WIDTH-1:0];
            default: next_pattern_data=PATTERN_ALL_ZEROS[DATA_WIDTH-1:0];
        endcase
    end

    //--------------------------------------------------------------------------
    // Synchronous FSM and registered outputs (active-high synchronous reset)
    //--------------------------------------------------------------------------
    always @(posedge clk) begin
        if (reset) begin
            state<=ST_IDLE;
            pattern_id<=PAT_ID_ZEROS;
            data_out<=PATTERN_ALL_ZEROS[DATA_WIDTH-1:0];
            data_valid<=1'b0;
            busy<=1'b0;
            all_done<=1'b0;
        end else begin
            case (state)
                ST_IDLE,
                ST_DONE: begin
                    busy<=1'b0;
                    data_valid<=1'b0;
                    if (start) begin
                        state<=ST_WAIT_DONE;
                        pattern_id<=next_pattern_id;
                        data_out<=next_pattern_data;
                        data_valid<=1'b1;
                        busy<=1'b1;
                        all_done<=1'b0;
                    end
                end

                ST_WAIT_DONE: begin
                    // Keep the current vector valid and ignore start until acknowledged.
                    busy<=1'b1;
                    all_done<=1'b0;
                    if (case_done) begin
                        state<=ST_WAIT_RELEASE;
                        data_valid<=1'b0;
                    end else begin
                        data_valid<=1'b1;
                    end
                end

                ST_WAIT_RELEASE: begin
                    // Do not advance or finish until case_done has returned low.
                    data_valid<=1'b0;
                    if (!case_done) begin
                        if (pattern_id<PAT_ID_LAST) begin
                            state<=ST_WAIT_DONE;
                            pattern_id<=next_pattern_id;
                            data_out<=next_pattern_data;
                            data_valid<=1'b1;
                            busy<=1'b1;
                        end else begin
                            state<=ST_DONE;
                            busy<=1'b0;
                            all_done<=1'b1;
                        end
                    end
                end

                default: begin
                    state<=ST_IDLE;
                    pattern_id<=PAT_ID_ZEROS;
                    data_out<=PATTERN_ALL_ZEROS[DATA_WIDTH-1:0];
                    data_valid<=1'b0;
                    busy<=1'b0;
                    all_done<=1'b0;
                end
            endcase
        end
    end

endmodule
