`timescale 1ns/1ps
module prog_pwm_meas_tb;
    reg clk=0, rst=1, pwm_in=0, pol_sel=0;
    reg [1:0] presc_sel=2'd0;
    reg [7:0] min_thresh=8'd10, max_thresh=8'd55;
    wire pwm_filt, measuring, meas_valid, glitch_rej, range_alarm;
    wire [7:0] pulse_width;
    prog_pwm_meas dut(clk, rst, pwm_in, pol_sel, presc_sel, min_thresh, max_thresh,
                      pwm_filt, measuring, pulse_width, meas_valid, glitch_rej, range_alarm);
    always #10 clk = ~clk; // 50 MHz (20ns)
    integer valid_cnt=0, glitch_cnt=0, alarm_cnt=0;
    always @(posedge clk) begin
        if (meas_valid) begin valid_cnt = valid_cnt + 1; if (range_alarm) alarm_cnt = alarm_cnt + 1; end
        if (glitch_rej) glitch_cnt = glitch_cnt + 1;
    end
    initial begin
        #50 rst = 0;
        #100 pwm_in = 1; #400 pwm_in = 0; // 20 cyc (valid)
        #200 pwm_in = 1; #35  pwm_in = 0; // 35ns glitch (rejected)
        #200 pwm_in = 1; #120 pwm_in = 0; // 6 cyc (too narrow -> alarm)
        #200 pwm_in = 1; #1300 pwm_in = 0;// 65 cyc (too wide -> alarm)
        #300;
        if (valid_cnt == 3 && glitch_cnt >= 1 && alarm_cnt == 2)
            $display("PASS: valid=%0d glitch=%0d alarm=%0d", valid_cnt, glitch_cnt, alarm_cnt);
        else
            $display("FAIL: valid=%0d glitch=%0d alarm=%0d", valid_cnt, glitch_cnt, alarm_cnt);
        $finish;
    end
endmodule
