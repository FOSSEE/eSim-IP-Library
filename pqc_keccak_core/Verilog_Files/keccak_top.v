// ============================================================================
// keccak_top.v  —  Keccak / SHA-3 / SHAKE top level
// mode : 0=SHA3-256, 1=SHA3-512, 2=SHAKE128, 3=SHAKE256
// sq_words : squeeze word count for SHAKE (ignored for SHA3)
// Input  : byte stream with in_valid/in_byte/in_ready, in_last pulse
// Output : 64-bit words with out_valid/out_word/out_ready
// done : one-cycle pulse when squeeze finishes
// ============================================================================
`timescale 1ns/1ps
module keccak_top (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [1:0]  mode,
    input  wire [15:0] sq_words,
    input  wire        start,
    input  wire        in_valid,
    input  wire [7:0]  in_byte,
    input  wire        in_last,
    output wire        in_ready,
    output wire        out_valid,
    output wire [63:0] out_word,
    input  wire        out_ready,
    output wire        busy,
    output wire        done
);

    wire        pad_valid;
    wire [7:0]  pad_byte;
    wire        pad_block_end;
    wire        pad_done;
    wire        pad_ready;

    keccak_pad u_pad (
        .clk           (clk),
        .rst_n         (rst_n),
        .mode          (mode),
        .start         (start),
        .in_valid      (in_valid),
        .in_byte       (in_byte),
        .in_last       (in_last),
        .in_ready      (in_ready),
        .out_valid     (pad_valid),
        .out_byte      (pad_byte),
        .out_block_end (pad_block_end),
        .out_done      (pad_done),
        .out_ready     (pad_ready)
    );

    keccak_sponge u_sponge (
        .clk           (clk),
        .rst_n         (rst_n),
        .mode          (mode),
        .sq_words      (sq_words),
        .start         (start),
        .pad_valid     (pad_valid),
        .pad_byte      (pad_byte),
        .pad_block_end (pad_block_end),
        .pad_done      (pad_done),
        .pad_ready     (pad_ready),
        .out_valid     (out_valid),
        .out_word      (out_word),
        .out_ready     (out_ready),
        .busy          (busy)
    );

    reg busy_d;
    always @(posedge clk) begin
        if (!rst_n) busy_d <= 1'b0;
        else        busy_d <= busy;
    end

    assign done = busy_d && !busy;

endmodule