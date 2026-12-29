`timescale 1ns/1ps
module adc_intf_cal_tb;
    reg clk=0, rst=1, adc_valid=0, cal_mode=0, cal_pt=0;
    reg [7:0] raw_code=0;
    wire [7:0] cal_code, offset_reg;
    wire [8:0] gain_q8;
    wire cal_valid, cal_done;
    adc_intf_cal dut(clk, rst, adc_valid, cal_mode, cal_pt, raw_code, cal_code, cal_valid, cal_done, offset_reg, gain_q8);
    always #10 clk = ~clk;
    task strobe(input [7:0] rc);
        begin
            raw_code = rc;
            @(negedge clk); adc_valid = 1;
            @(negedge clk); adc_valid = 0;
        end
    endtask
    initial begin
        #35 rst = 0;
        // Zero-scale cal: offset = 12
        cal_mode = 1; cal_pt = 0; strobe(8'd12);
        repeat(4) @(posedge clk);
        // Full-scale cal: fs_raw = 229 (span=217 -> gain_q8 = 65280/217 = 300)
        cal_pt = 1; strobe(8'd229);
        @(posedge cal_done); repeat(2) @(posedge clk);
        cal_mode = 0;
        strobe(8'd120); @(posedge clk); @(negedge clk);
        if (offset_reg == 8'd12 && gain_q8 >= 9'd300 && gain_q8 <= 9'd302)
            $display("PASS: offset=%0d gain_q8=%0d midscale_cal=%0d", offset_reg, gain_q8, cal_code);
        else
            $display("FAIL: offset=%0d gain_q8=%0d cal=%0d", offset_reg, gain_q8, cal_code);
        $finish;
    end
endmodule
