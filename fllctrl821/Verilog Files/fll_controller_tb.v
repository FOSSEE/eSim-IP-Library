`timescale 1ns/1ps
module fll_controller_tb;
    reg clk_sys=0, rst=1, osc_in=0;
    reg [4:0] target_cnt=5'd8;
    wire gate_en, err_neg, locked;
    wire [4:0] meas_cnt, err_mag;
    wire [7:0] ctrl_code;
    fll_controller dut(clk_sys, rst, osc_in, target_cnt, gate_en, meas_cnt, ctrl_code, err_neg, err_mag, locked);
    always #10 clk_sys = ~clk_sys; // 50 MHz
    always #250 osc_in = ~osc_in;  // 2 MHz -> 8 edges per 4us gate
    initial begin
        #50 rst = 0;
        #12000;
        if (meas_cnt == 5'd8 && locked == 1'b1)
            $display("PASS: FLL measured 8 edges and locked");
        else
            $display("FAIL: meas_cnt=%0d locked=%0b", meas_cnt, locked);
        $finish;
    end
endmodule
