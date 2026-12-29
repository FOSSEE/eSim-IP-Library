`timescale 1ns/1ps
// Programmable Pulse Width Measurement IP RTL
// Features: selectable polarity, 3-sample glitch filter, programmable prescaler (1/2/4/8),
//           12-bit pulse width latch, min/max threshold range alarm.
module prog_pwm_meas (
    input  wire        clk,
    input  wire        rst,
    input  wire        pwm_in,
    input  wire        pol_sel,     // 0: active-high pulse, 1: active-low pulse
    input  wire [1:0]  presc_sel,   // 0:/1, 1:/2, 2:/4, 3:/8
    input  wire [7:0]  min_thresh,
    input  wire [7:0]  max_thresh,
    output reg         pwm_filt,
    output reg         measuring,
    output reg  [7:0]  pulse_width,
    output reg         meas_valid,
    output reg         glitch_rej,
    output reg         range_alarm
);
    // 2-FF synchronizer + polarity mux
    reg sync1, sync2;
    wire pol_sig = sync2 ^ pol_sel;

    // 3-sample majority/consensus glitch filter
    reg [2:0] filt_sr;
    reg       filt_prev;
    reg       raw_active;

    reg [2:0] presc_cnt;
    reg [7:0] width_cnt;
    wire [2:0] presc_lim = (presc_sel == 2'd0) ? 3'd0 :
                           (presc_sel == 2'd1) ? 3'd1 :
                           (presc_sel == 2'd2) ? 3'd3 : 3'd7;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sync1       <= 1'b0;
            sync2       <= 1'b0;
            filt_sr     <= 3'b000;
            pwm_filt    <= 1'b0;
            filt_prev   <= 1'b0;
            raw_active  <= 1'b0;
            measuring   <= 1'b0;
            presc_cnt   <= 3'd0;
            width_cnt   <= 8'd0;
            pulse_width <= 8'd0;
            meas_valid  <= 1'b0;
            glitch_rej  <= 1'b0;
            range_alarm <= 1'b0;
        end else begin
            sync1      <= pwm_in;
            sync2      <= sync1;
            filt_sr    <= {filt_sr[1:0], pol_sig};
            filt_prev  <= pwm_filt;
            meas_valid <= 1'b0;
            glitch_rej <= 1'b0;

            // Detect short glitch rejected before filter settles to 3'b111
            if (pol_sig && !pwm_filt)
                raw_active <= 1'b1;
            else if (!pol_sig && !pwm_filt && raw_active) begin
                raw_active <= 1'b0;
                if (filt_sr != 3'b111)
                    glitch_rej <= 1'b1;
            end else if (pwm_filt) begin
                raw_active <= 1'b0;
            end

            // Strict 3-consecutive-sample debounce
            if ({filt_sr[1:0], pol_sig} == 3'b111)      pwm_filt <= 1'b1;
            else if ({filt_sr[1:0], pol_sig} == 3'b000) pwm_filt <= 1'b0;

            // Pulse-width measurement FSM on filtered edges
            if (pwm_filt && !filt_prev) begin
                // Start of valid pulse (already seen 3 samples high -> init count to 1)
                measuring <= 1'b1;
                presc_cnt <= 3'd0;
                width_cnt <= 8'd1;
            end else if (pwm_filt && measuring) begin
                if (presc_cnt == presc_lim) begin
                    presc_cnt <= 3'd0;
                    if (width_cnt < 8'd255)
                        width_cnt <= width_cnt + 8'd1;
                end else begin
                    presc_cnt <= presc_cnt + 3'd1;
                end
            end else if (!pwm_filt && filt_prev && measuring) begin
                // End of pulse: latch result and check threshold window
                measuring   <= 1'b0;
                pulse_width <= width_cnt;
                meas_valid  <= 1'b1;
                range_alarm <= (width_cnt < min_thresh) || (width_cnt > max_thresh);
            end
        end
    end
endmodule
