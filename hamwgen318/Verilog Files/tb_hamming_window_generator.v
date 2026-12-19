`timescale 1ns / 1ps

module tb_hamming_window_generator;

    // Testbench signals
    reg clk;
    reg rst;
    reg start;
    
    wire [15:0] coeff_out;
    wire valid;
    wire done;

    // Instantiate the Unit Under Test (UUT)
    hamming_window_generator uut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .coeff_out(coeff_out),
        .valid(valid),
        .done(done)
    );

    // Clock generation: 10ns period (100 MHz)
    always #5 clk = ~clk;

    initial begin
        // Initialize signals
        clk = 0;
        rst = 1;
        start = 0;

        // Set up waveform dumping for Vivado / GTKWave
        $dumpfile("hamming_tb.vcd");
        $dumpvars(0, tb_hamming_window_generator);

        // Monitor changes in the console
        $monitor("Time=%0t | rst=%b | start=%b | coeff_out=%d | valid=%b | done=%b", 
                 $time, rst, start, coeff_out, valid, done);

        // Apply Reset
        #20;
        rst = 0;
        #20;

        // ----------------------------------------------------
        // TEST CASE 1: Trigger the first Hamming window
        // ----------------------------------------------------
        $display("--- Starting First Window Generation ---");
        start = 1;
        
        // Wait until the 'done' flag is asserted by the module
        wait(done == 1'b1);
        
        // Hold start high for one more clock cycle to observe 'done', then drop it
        #10; 
        start = 0;
        $display("--- First Window Complete ---");

        // Wait a few cycles to ensure 'done' clears and idle state holds
        #40;

        // ----------------------------------------------------
        // TEST CASE 2: Trigger a second Hamming window
        // ----------------------------------------------------
        $display("--- Starting Second Window Generation ---");
        start = 1;
        
        // Wait until the 'done' flag is asserted again
        wait(done == 1'b1);
        
        #10;
        start = 0;
        $display("--- Second Window Complete ---");

        // Add some buffer time at the end of the simulation
        #50;
        $finish;
    end

endmodule