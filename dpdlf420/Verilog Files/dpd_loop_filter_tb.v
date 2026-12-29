`timescale 1ns/1ps
module dpd_loop_filter_tb;
    reg clk_sys=0, rst=1, clk_ref=0, clk_fb=0;
    wire up, dn, phase_err_neg, locked;
    wire [7:0] ctrl_word, phase_err_mag;
    dpd_loop_filter dut(clk_sys, rst, clk_ref, clk_fb, up, dn, ctrl_word, phase_err_mag, phase_err_neg, locked);
    always #25 clk_sys = ~clk_sys;
    always #500 clk_ref = ~clk_ref;
    always #650 clk_fb = ~clk_fb; // slower feedback -> ctrl_word should climb
    initial begin
        #120 rst = 0;
        #20000;
        if (ctrl_word > 8'd80) $display("PASS: DPD+LF raised ctrl_word from 40 to %0d", ctrl_word);
        else $display("FAIL: ctrl_word=%0d", ctrl_word);
        $finish;
    end
endmodule
