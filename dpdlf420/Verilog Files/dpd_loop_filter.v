`timescale 1ns/1ps
// Digital Phase-Frequency Detector (PFD) + PI Loop Filter (ADPLL Core)
// Synchronous 20 MHz update; self-resetting UP/DN PFD drives damped PI loop.
module dpd_loop_filter (
    input  wire       clk_sys,
    input  wire       rst,
    input  wire       clk_ref,
    input  wire       clk_fb,
    output reg        up,
    output reg        dn,
    output reg  [7:0] ctrl_word,
    output reg  [7:0] phase_err_mag,
    output reg        phase_err_neg,
    output reg        locked
);
    reg ref_d, fb_d;
    wire ref_rise = clk_ref & ~ref_d;
    wire fb_rise  = clk_fb  & ~fb_d;

    reg signed [12:0] integ;
    reg [6:0] lock_cnt;
    reg signed [12:0] next_integ;
    reg signed [13:0] raw_ctrl;
    reg signed [1:0]  err;
    reg next_up, next_dn;

    always @(posedge clk_sys or posedge rst) begin
        if (rst) begin
            ref_d         <= 1'b0;
            fb_d          <= 1'b0;
            up            <= 1'b0;
            dn            <= 1'b0;
            integ         <= 13'sd0;
            ctrl_word     <= 8'd48;   // Starts ~24% below lock frequency
            phase_err_mag <= 8'd0;
            phase_err_neg <= 1'b0;
            locked        <= 1'b0;
            lock_cnt      <= 7'd0;
        end else begin
            ref_d <= clk_ref;
            fb_d  <= clk_fb;

            // Combinational next PFD state (avoids 1-cycle extra phase lag)
            next_up = up;
            next_dn = dn;
            if (ref_rise && fb_rise) begin
                next_up = 1'b0;
                next_dn = 1'b0;
            end else if (ref_rise) begin
                if (dn) next_dn = 1'b0;
                else    next_up = 1'b1;
            end else if (fb_rise) begin
                if (up) next_up = 1'b0;
                else    next_dn = 1'b1;
            end
            up <= next_up;
            dn <= next_dn;

            if (next_up && !next_dn)      err =  2'sd1;
            else if (next_dn && !next_up) err = -2'sd1;
            else                          err =  2'sd0;

            // Damped PI loop: base(48) + Kp*err + (integ >>> 4)
            next_integ = integ + err * 13'sd2;
            if (next_integ > 13'sd3500)       next_integ = 13'sd3500;
            else if (next_integ < -13'sd3500) next_integ = -13'sd3500;
            integ <= next_integ;

            raw_ctrl = 14'sd48 + err * 14'sd42 + (next_integ >>> 4);
            if (raw_ctrl > 14'sd255)    ctrl_word <= 8'd255;
            else if (raw_ctrl < 14'sd0) ctrl_word <= 8'd0;
            else                        ctrl_word <= raw_ctrl[7:0];

            // Filtered phase-error magnitude (counts consecutive UP/DN ticks per cycle)
            if (err == 2'sd0) begin
                phase_err_mag <= (phase_err_mag >= 8'd2) ? (phase_err_mag - 8'd2) : 8'd0;
                if (lock_cnt < 7'd60) lock_cnt <= lock_cnt + 7'd1;
                else if (phase_err_mag <= 8'd18) locked <= 1'b1;
            end else begin
                phase_err_neg <= (err < 2'sd0);
                phase_err_mag <= (phase_err_mag < 8'd240) ? (phase_err_mag + 8'd6) : 8'd255;
                lock_cnt      <= 7'd0;
                if (phase_err_mag > 8'd24) locked <= 1'b0;
            end
        end
    end
endmodule
