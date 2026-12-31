`timescale 1ns / 1ps

module tb_agc;
    reg clk;
    reg rst;
    reg signed [7:0] xin;
    reg [7:0] target;
    wire signed [7:0] yout;
    wire [7:0] gain;
    
    // Instantiate the 8-bit AGC module
    agc uut (
        .clk(clk),
        .rst(rst),
        .xin(xin),
        .target(target),
        .yout(yout),
        .gain(gain)
    );
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 100MHz clock
    end
    
    // Test sequence
    initial begin
        rst = 1;
        xin = 0;
        
        // Target is set to 100. 
        // (Maximum output for 8-bit signed is 127, so 100 leaves some headroom).
        target = 8'd100; 
        
        #20 rst = 0;
        
        // Scenario 1: Input amplitude is 30 (lower than target 100)
        // The AGC should increase the gain.
        repeat (50) begin
            #10 xin = 8'd30;
            #10 xin = -8'd30;
        end
        
        // Scenario 2: Input amplitude suddenly increases to 120
        // The AGC should decrease the gain.
        repeat (50) begin
            #10 xin = 8'd120;
            #10 xin = -8'd120;
        end
        
        $finish;
    end
    
    // Monitor and dump waves
    initial begin
        $monitor("Time=%0t | xin=%d | yout=%d | gain=%d", $time, xin, yout, gain);
        $dumpfile("agc.vcd");
        $dumpvars(0, tb_agc);
    end
endmodule
