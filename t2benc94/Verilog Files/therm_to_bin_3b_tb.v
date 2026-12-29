`timescale 1ns/1ps
module therm_to_bin_3b_tb;
    reg clk=0, rst=1;
    reg [6:0] therm=0;
    wire [2:0] bin_out;
    wire bubble_err;
    therm_to_bin_3b dut(clk, rst, therm, bin_out, bubble_err);
    always #25 clk = ~clk;
    integer k, errs=0;
    initial begin
        #60 rst = 0;
        for (k = 0; k <= 7; k = k + 1) begin
            therm = (7'd1 << k) - 7'd1;
            @(posedge clk); @(negedge clk);
            if (bin_out !== k[2:0] || bubble_err !== 1'b0) begin
                $display("FAIL k=%0d bin=%0d bub=%0b", k, bin_out, bubble_err);
                errs = errs + 1;
            end
        end
        // Bubble error test: 0001011 (ones=3, bubble present)
        therm = 7'b0001011;
        @(posedge clk); @(negedge clk);
        if (bin_out !== 3'd3 || bubble_err !== 1'b1) errs = errs + 1;
        if (errs == 0) $display("PASS: all 8 codes + bubble suppression verified");
        else $display("FAIL: %0d errors", errs);
        $finish;
    end
endmodule
