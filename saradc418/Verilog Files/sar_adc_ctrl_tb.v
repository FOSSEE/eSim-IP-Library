`timescale 1ns/1ps
module sar_adc_ctrl_tb;
    reg clk=0, rst=1, start=0;
    wire sample_en, eoc;
    wire [7:0] dac_code, dout;
    reg [7:0] target;
    wire comp = (target >= dac_code);
    sar_adc_ctrl dut(clk, rst, start, comp, sample_en, eoc, dac_code, dout);
    always #50 clk = ~clk;
    integer errs = 0;
    task run_conv(input [7:0] vin_code);
        begin
            target = vin_code;
            @(negedge clk); start = 1;
            @(negedge clk); start = 0;
            @(posedge eoc); @(negedge clk);
            if (dout !== vin_code) begin
                $display("FAIL target=%0d got=%0d", vin_code, dout);
                errs = errs + 1;
            end
        end
    endtask
    initial begin
        #180 rst = 0;
        run_conv(8'd37);
        run_conv(8'd128);
        run_conv(8'd205);
        run_conv(8'd85);
        run_conv(8'd242);
        if (errs == 0) $display("PASS: all 5 SAR conversions exact");
        else $display("FAIL: %0d errors", errs);
        $finish;
    end
endmodule
