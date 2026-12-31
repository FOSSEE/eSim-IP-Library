`timescale 1ns/1ps
// Frequency-Locked Loop (FLL) Controller RTL
// Counts oscillator rising edges inside a fixed 4us gate window (200 cycles @ 50MHz).
// Compares against programmable target_cnt and updates 8-bit VCO control word.
module fll_controller (
    input  wire       clk_sys,
    input  wire       rst,
    input  wire       osc_in,
    input  wire [4:0] target_cnt,
    output reg        gate_en,
    output reg  [4:0] meas_cnt,
    output reg  [7:0] ctrl_code,
    output reg        err_neg,
    output reg  [4:0] err_mag,
    output reg        locked
);
    reg osc_s1, osc_s2;
    wire osc_rise = osc_s1 & ~osc_s2;

    reg [7:0] gate_timer;
    reg [4:0] edge_cnt;
    reg signed [9:0] next_ctrl;
    reg signed [6:0] ferr;

    localparam [7:0] GATE_MAX = 8'd199; // 200 * 20ns = 4.0us measurement window

    always @(posedge clk_sys or posedge rst) begin
        if (rst) begin
            osc_s1     <= 1'b0;
            osc_s2     <= 1'b0;
            gate_timer <= 8'd0;
            edge_cnt   <= 5'd0;
            meas_cnt   <= 5'd0;
            ctrl_code  <= 8'd32; // Starts low (~0.9 MHz)
            err_neg    <= 1'b0;
            err_mag    <= 5'd0;
            locked     <= 1'b0;
            gate_en    <= 1'b1;
        end else begin
            osc_s1 <= osc_in;
            osc_s2 <= osc_s1;

            if (gate_timer == GATE_MAX) begin
                gate_timer <= 8'd0;
                gate_en    <= ~gate_en;
                // Latch final count including edge arriving on this cycle
                meas_cnt <= edge_cnt + (osc_rise ? 5'd1 : 5'd0);
                ferr = $signed({2'b00, target_cnt}) - $signed({2'b00, edge_cnt + (osc_rise ? 5'd1 : 5'd0)});
                if (ferr < 0) begin
                    err_neg <= 1'b1;
                    err_mag <= (-ferr);
                end else begin
                    err_neg <= 1'b0;
                    err_mag <= ferr;
                end
                // Deadband lock check: |err| <= 0 (exact count) or 1
                locked <= (ferr >= -1 && ferr <= 1);
                // Integral update (Kp/Ki = 12 codes per count error for fast damping)
                next_ctrl = $signed({2'b00, ctrl_code}) + ferr * 10'sd10;
                if (next_ctrl > 10'sd255)    ctrl_code <= 8'd255;
                else if (next_ctrl < 10'sd0) ctrl_code <= 8'd0;
                else                         ctrl_code <= next_ctrl[7:0];
                edge_cnt <= 5'd0;
            end else begin
                gate_timer <= gate_timer + 8'd1;
                if (osc_rise && edge_cnt < 5'd31)
                    edge_cnt <= edge_cnt + 5'd1;
            end
        end
    end
endmodule
