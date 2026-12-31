// ============================================================================
// keccak_f1600.v  —  iterative 24-round Keccak-f[1600]
// start is sampled as a one-cycle pulse; done is a one-cycle pulse.
// ============================================================================
`timescale 1ns/1ps
module keccak_f1600 (
    input  wire          clk,
    input  wire          rst_n,
    input  wire          start,
    input  wire [1599:0] state_in,
    output reg  [1599:0] state_out,
    output reg           done
);

    function [63:0] rc_lut;
        input [4:0] idx;
        begin
            case (idx)
                5'd0  : rc_lut = 64'h0000000000000001;
                5'd1  : rc_lut = 64'h0000000000008082;
                5'd2  : rc_lut = 64'h800000000000808A;
                5'd3  : rc_lut = 64'h8000000080008000;
                5'd4  : rc_lut = 64'h000000000000808B;
                5'd5  : rc_lut = 64'h0000000080000001;
                5'd6  : rc_lut = 64'h8000000080008081;
                5'd7  : rc_lut = 64'h8000000000008009;
                5'd8  : rc_lut = 64'h000000000000008A;
                5'd9  : rc_lut = 64'h0000000000000088;
                5'd10 : rc_lut = 64'h0000000080008009;
                5'd11 : rc_lut = 64'h000000008000000A;
                5'd12 : rc_lut = 64'h000000008000808B;
                5'd13 : rc_lut = 64'h800000000000008B;
                5'd14 : rc_lut = 64'h8000000000008089;
                5'd15 : rc_lut = 64'h8000000000008003;
                5'd16 : rc_lut = 64'h8000000000008002;
                5'd17 : rc_lut = 64'h8000000000000080;
                5'd18 : rc_lut = 64'h000000000000800A;
                5'd19 : rc_lut = 64'h800000008000000A;
                5'd20 : rc_lut = 64'h8000000080008081;
                5'd21 : rc_lut = 64'h8000000000008080;
                5'd22 : rc_lut = 64'h0000000080000001;
                5'd23 : rc_lut = 64'h8000000080008008;
                default: rc_lut = 64'h0000000000000000;
            endcase
        end
    endfunction

    reg  [4:0]    round_idx;
    reg           running;
    reg  [1599:0] state_reg;
    wire [1599:0] round_out;

    keccak_round u_round (
        .state_in    (state_reg),
        .round_const (rc_lut(round_idx)),
        .state_out   (round_out)
    );

    always @(posedge clk) begin
        if (!rst_n) begin
            round_idx <= 5'd0;
            running   <= 1'b0;
            done      <= 1'b0;
            state_reg <= 1600'b0;
            state_out <= 1600'b0;
        end else if (start && !running) begin
            round_idx <= 5'd0;
            running   <= 1'b1;
            done      <= 1'b0;
            state_reg <= state_in;
        end else if (running) begin
            if (round_idx == 5'd23) begin
                state_out <= round_out;
                running   <= 1'b0;
                done      <= 1'b1;
            end else begin
                state_reg <= round_out;
                round_idx <= round_idx + 5'd1;
            end
        end else begin
            done <= 1'b0;
        end
    end

endmodule