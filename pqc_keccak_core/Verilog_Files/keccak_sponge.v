// ============================================================================
// keccak_sponge.v  —  sponge construction around keccak_f1600
// Modes: 0=SHA3-256, 1=SHA3-512, 2=SHAKE128, 3=SHAKE256
// sq_words: number of 64-bit words to squeeze (ignored for SHA3).
// ============================================================================
`timescale 1ns/1ps
module keccak_sponge (
    input  wire         clk,
    input  wire         rst_n,
    input  wire [1:0]   mode,
    input  wire [15:0]  sq_words,
    input  wire         start,
    // padder interface
    input  wire         pad_valid,
    input  wire [7:0]   pad_byte,
    input  wire         pad_block_end,
    input  wire         pad_done,
    output wire         pad_ready,
    // squeeze output
    output wire         out_valid,
    output wire [63:0]  out_word,
    input  wire         out_ready,
    output wire         busy
);

    localparam S_IDLE   = 3'd0;
    localparam S_ABSORB = 3'd1;
    localparam S_PERM_A = 3'd2;
    localparam S_PERM_F = 3'd3;
    localparam S_SQZ    = 3'd4;
    localparam S_PERM_S = 3'd5;
    localparam S_DONE   = 3'd6;

    function [8:0] rate_bytes;
        input [1:0] m;
        begin
            case (m)
                2'd0: rate_bytes = 9'd136;
                2'd1: rate_bytes = 9'd72;
                2'd2: rate_bytes = 9'd168;
                default: rate_bytes = 9'd136;
            endcase
        end
    endfunction

    wire [8:0] rate_b    = rate_bytes(mode);
    wire [8:0] rate_m1   = rate_b - 9'd1;
    wire [5:0] rate_lm1  = {rate_b[8:3]} - 6'd1;   // rate_lanes - 1

    reg  [2:0]    state;
    reg  [8:0]    bpos;
    reg  [5:0]    lpos;
    reg  [15:0]   sq_remaining;
    reg  [1599:0] state_bits;
    reg           perm_go;
    reg           perm_phase;
    reg           busy_r;

    wire [1599:0] perm_out;
    wire          perm_done;

    keccak_f1600 u_perm (
        .clk       (clk),
        .rst_n     (rst_n),
        .start     (perm_go),
        .state_in  (state_bits),
        .state_out (perm_out),
        .done      (perm_done)
    );

    assign pad_ready = (state == S_ABSORB);
    assign out_valid = (state == S_SQZ);
    assign out_word  = state_bits[{lpos, 6'b000000} +: 64];
    assign busy      = busy_r;

    always @(posedge clk) begin
        if (!rst_n) begin
            state        <= S_IDLE;
            bpos         <= 9'd0;
            lpos         <= 6'd0;
            sq_remaining <= 16'd0;
            state_bits   <= 1600'b0;
            perm_go      <= 1'b0;
            perm_phase   <= 1'b0;
            busy_r       <= 1'b0;
        end else begin
            perm_go <= 1'b0;

            case (state)
                S_IDLE: begin
                    if (start) begin
                        state_bits <= 1600'b0;
                        bpos       <= 9'd0;
                        lpos       <= 6'd0;
                        busy_r     <= 1'b1;
                        perm_phase <= 1'b0;
                        if (mode[1])
                            sq_remaining <= (sq_words == 16'd0) ? 16'd1 : sq_words;
                        else if (mode == 2'd0)
                            sq_remaining <= 16'd4;   // SHA3-256
                        else
                            sq_remaining <= 16'd8;   // SHA3-512
                        state <= S_ABSORB;
                    end
                end

                S_ABSORB: begin
                    if (pad_valid) begin
                        state_bits[{bpos, 3'b000} +: 8] <=
                            state_bits[{bpos, 3'b000} +: 8] ^ pad_byte;
                        if (pad_block_end) begin
                            state      <= pad_done ? S_PERM_F : S_PERM_A;
                            perm_phase <= 1'b0;
                        end
                        bpos <= (bpos == rate_m1) ? 9'd0 : (bpos + 9'd1);
                    end
                end

                S_PERM_A: begin
                    if (!perm_phase) begin
                        perm_go    <= 1'b1;
                        perm_phase <= 1'b1;
                    end else if (perm_done) begin
                        state_bits <= perm_out;
                        bpos       <= 9'd0;
                        perm_phase <= 1'b0;
                        state      <= S_ABSORB;
                    end
                end

                S_PERM_F: begin
                    if (!perm_phase) begin
                        perm_go    <= 1'b1;
                        perm_phase <= 1'b1;
                    end else if (perm_done) begin
                        state_bits <= perm_out;
                        lpos       <= 6'd0;
                        perm_phase <= 1'b0;
                        state      <= S_SQZ;
                    end
                end

                S_SQZ: begin
                    if (out_ready) begin
                        if (sq_remaining == 16'd1) begin
                            busy_r <= 1'b0;
                            state  <= S_DONE;
                        end else begin
                            sq_remaining <= sq_remaining - 16'd1;
                            if (lpos == rate_lm1) begin
                                lpos       <= 6'd0;
                                perm_phase <= 1'b0;
                                state      <= S_PERM_S;
                            end else begin
                                lpos <= lpos + 6'd1;
                            end
                        end
                    end
                end

                S_PERM_S: begin
                    if (!perm_phase) begin
                        perm_go    <= 1'b1;
                        perm_phase <= 1'b1;
                    end else if (perm_done) begin
                        state_bits <= perm_out;
                        lpos       <= 6'd0;
                        perm_phase <= 1'b0;
                        state      <= S_SQZ;
                    end
                end

                S_DONE: begin
                    if (start) state <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end

endmodule