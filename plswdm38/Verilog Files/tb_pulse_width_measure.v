`timescale 1ns / 1ps

module tb_pulse_width_measure;

    // Inputs
    reg clk;
    reg rst;
    reg pulse_in;

    // Output
    wire [7:0] width_out;

    // Instantiate the design
    pulse_width_measure uut (
        .clk(clk),
        .rst(rst),
        .pulse_in(pulse_in),
        .width_out(width_out)
    );

    // Clock generation: 100 MHz
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin

        // Initialize inputs
        rst = 1;
        pulse_in = 0;

        // Apply reset
        #20;
        rst = 0;

        // TEST 1: 5 clock cycles
        @(negedge clk);
        pulse_in = 1;

        repeat(5)
            @(negedge clk);

        pulse_in = 0;

        #10;
        $display("Test 1: Expected = 5, Actual = %d",
                  width_out);

        // TEST 2: 10 clock cycles
        repeat(3)
            @(negedge clk);

        pulse_in = 1;

        repeat(10)
            @(negedge clk);

        pulse_in = 0;

        #10;
        $display("Test 2: Expected = 10, Actual = %d",
                  width_out);

        // TEST 3: 20 clock cycles
        repeat(3)
            @(negedge clk);

        pulse_in = 1;

        repeat(20)
            @(negedge clk);

        pulse_in = 0;

        #10;
        $display("Test 3: Expected = 20, Actual = %d",
                  width_out);

        // Finish simulation
        #20;
        $display("Simulation completed.");
        $finish;

    end

endmodule