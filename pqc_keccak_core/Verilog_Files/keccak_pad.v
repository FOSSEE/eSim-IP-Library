`timescale 1ns/1ps
// ============================================================================
// keccak_pad.v  —  byte-stream padder for Keccak sponge
// Protocol:
//   * data bytes: in_valid/in_byte/in_ready handshake
//   * in_last is a one-cycle pulse, either accompanying the last data byte
//     (in_valid=1) or, for an empty message, asserted with in_valid=0.
//   * output: out_valid/out_byte/out_ready, out_block_end marks the last
//     byte of a rate block, out_done marks the very last absorb byte.
// Domain separation: 0x06 for SHA3-256/512, 0x1F for SHAKE128/256.
// ============================================================================
module keccak_pad (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [1:0] mode,
    input  wire       start,
    input  wire       in_valid,
    input  wire [7:0] in_byte,
    input  wire       in_last,
    output wire       in_ready,
    output wire       out_valid,
    output wire [7:0] out_byte,
    output wire       out_block_end,
    output wire       out_done,
    input  wire       out_ready
);

    function [8:0] rate_bytes;
        input [1:0] m;
        begin
            case (m)
                2'd0: rate_bytes = 9'd136;  // SHA3-256
                2'd1: rate_bytes = 9'd72;   // SHA3-512
                2'd2: rate_bytes = 9'd168;  // SHAKE128
                default: rate_bytes = 9'd136;// SHAKE256
            endcase
        end
    endfunction

    localparam S_PASS = 2'd0;
    localparam S_DS   = 2'd1;
    localparam S_ZERO = 2'd2;
    localparam S_DONE = 2'd3;

    reg  [1:0] state;
    reg  [8:0] pos;

    wire [8:0] rate_m1   = rate_bytes(mode) - 9'd1;
    wire       pos_last  = (pos == rate_m1);
    wire [7:0] ds_val    = mode[1] ? 8'h1F : 8'h06;

    assign in_ready = (state == S_PASS) && out_ready;

    assign out_valid = (state == S_PASS) ? in_valid :
                       (state == S_DS)   ? 1'b1     :
                       (state == S_ZERO) ? 1'b1     : 1'b0;

    assign out_byte = (state == S_PASS) ? in_byte :
                      (state == S_DS)   ? (ds_val | (pos_last ? 8'h80 : 8'h00)) :
                      (state == S_ZERO) ? (pos_last ? 8'h80 : 8'h00) : 8'h00;

    assign out_block_end = ((state == S_PASS) || (state == S_DS) ||
                            (state == S_ZERO)) && pos_last;

    assign out_done = ((state == S_DS) || (state == S_ZERO)) && pos_last;

    always @(posedge clk) begin
        if (!rst_n) begin
            state <= S_PASS;
            pos   <= 9'd0;
        end else if (start) begin
            state <= S_PASS;
            pos   <= 9'd0;
        end else begin
            case (state)
                S_PASS: begin
                    if (in_valid && out_ready) begin
                        pos <= pos_last ? 9'd0 : pos + 9'd1;
                        if (in_last) state <= S_DS;
                    end else if (in_last && out_ready) begin
                        state <= S_DS;
                    end
                end
                S_DS: begin
                    if (out_ready) begin
                        if (pos_last) state <= S_DONE;
                        else begin
                            pos   <= pos + 9'd1;
                            state <= S_ZERO;
                        end
                    end
                end
                S_ZERO: begin
                    if (out_ready) begin
                        if (pos_last) state <= S_DONE;
                        else pos <= pos + 9'd1;
                    end
                end
                S_DONE: begin
                    // wait for next start
                end
                default: state <= S_PASS;
            endcase
        end
    end

endmodule