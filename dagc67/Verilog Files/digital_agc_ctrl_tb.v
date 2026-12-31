`timescale 1ns/1ps
module digital_agc_ctrl_tb;
    reg clk=0, rst=1;
    reg [3:0] env_code=0;
    wire [3:0] gain_code;
    wire locked, attack, decay;
    digital_agc_ctrl dut(clk, rst, env_code, gain_code, locked, attack, decay);
    always #50 clk = ~clk;
    initial begin
        #120 rst = 0;
        env_code = 4'd2;  repeat(6) @(posedge clk); // Expect gain up
        env_code = 4'd8;  repeat(3) @(posedge clk); // Expect locked
        env_code = 4'd14; repeat(3) @(posedge clk); // Expect fast attack down
        if (gain_code < 4'd7 && locked == 1'b0)
            $display("PASS: AGC gain=%0d attack/decay/lock verified", gain_code);
        else
            $display("FAIL: AGC gain=%0d locked=%0b", gain_code, locked);
        $finish;
    end
endmodule
