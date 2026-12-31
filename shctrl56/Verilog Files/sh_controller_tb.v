`timescale 1ns/1ps
module sh_controller_tb;
    reg clk=0, rst=1, eoc=0;
    reg [1:0] acq_sel=2'd1;
    wire sw_track, sw_hold, soc_adc;
    wire [2:0] state_out;
    sh_controller dut(clk, rst, eoc, acq_sel, sw_track, sw_hold, soc_adc, state_out);
    always #50 clk = ~clk;
    integer ovlp=0;
    always @(posedge clk) if (sw_track && sw_hold) ovlp = ovlp + 1;
    initial begin
        #120 rst = 0;
        @(posedge soc_adc);
        repeat(6) @(posedge clk); eoc = 1;
        @(posedge clk); eoc = 0;
        repeat(15) @(posedge clk);
        if (ovlp == 0) $display("PASS: zero switch overlap verified");
        else $display("FAIL: %0d overlap cycles", ovlp);
        $finish;
    end
endmodule
