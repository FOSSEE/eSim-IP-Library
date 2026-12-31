`timescale 1ns / 1ps

module tb_median_filter_3;

    reg clk;
    reg rst;
    reg [7:0] data_in;
    wire [7:0] data_out;

    median_filter_3 uut (
        .clk(clk),
        .rst(rst),
        .data_in(data_in),
        .data_out(data_out)
    );

    // 100 MHz Clock
    always #5 clk = ~clk;

    initial begin
        // Initialize Setup
        clk = 0;
        rst = 1;
        data_in = 8'd0;

        $dumpfile("median_tb.vcd");
        $dumpvars(0, tb_median_filter_3);
        $monitor("Time=%0t | data_in=%3d | reg_a=%3d reg_b=%3d reg_c=%3d | data_out=%3d", 
                 $time, data_in, uut.reg_a, uut.reg_b, uut.reg_c, data_out);

        // Apply Reset
        #20;
        rst = 0;

        // Apply a normal rising signal
        #10 data_in = 8'd10;
        #10 data_in = 8'd12;
        #10 data_in = 8'd14;
        
        // Inject an impulse noise spike (e.g., 200)
        #10 data_in = 8'd200; 
        
        // Return to normal signal trend
        #10 data_in = 8'd16;
        #10 data_in = 8'd18;
        #10 data_in = 8'd20;

        #30;
        $finish;
    end

endmodule