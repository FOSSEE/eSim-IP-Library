`timescale 1ns/1ps

module int8_rq_tb;

    reg clk;
    reg reset;
    reg valid_in;

    reg signed [31:0] data_in;
    reg signed [7:0] scale;
    reg [4:0] shift;

    wire signed [7:0] data_out;
    wire valid_out;

    int8_rq uut (
        .clk(clk),
        .reset(reset),
        .valid_in(valid_in),
        .data_in(data_in),
        .scale(scale),
        .shift(shift),
        .data_out(data_out),
        .valid_out(valid_out)
    );

    always #5 clk = ~clk;

    initial begin

        clk = 0;
        reset = 1;
        valid_in = 0;
        data_in = 0;
        scale = 1;
        shift = 0;

        #10 reset = 0;

        // Test 1: Zero
        #10;
        valid_in = 1;
        data_in = 0;
        scale = 2;
        shift = 1;

        // Test 2: Positive
        #10;
        data_in = 50;
        scale = 2;
        shift = 1;

        // Test 3: Negative
        #10;
        data_in = -50;
        scale = 2;
        shift = 1;

        // Test 4: Positive saturation
        #10;
        data_in = 200;
        scale = 2;
        shift = 0;

        // Test 5: Negative saturation
        #10;
        data_in = -200;
        scale = 2;
        shift = 0;

        // Test 6: Rounding
        #10;
        data_in = 7;
        scale = 1;
        shift = 1;

        #10;
        valid_in = 0;

        #30;
        $finish;

    end

    initial begin
        $monitor("Time=%0t Input=%d Scale=%d Shift=%d Output=%d Valid=%b",
                 $time, data_in, scale, shift, data_out, valid_out);
    end

endmodule