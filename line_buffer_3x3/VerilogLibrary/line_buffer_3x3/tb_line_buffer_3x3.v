`timescale 1ns/1ps

module line_buffer_3x3_tb;

    parameter IMG_WIDTH = 8;

    reg clk;
    reg rst_n;
    reg pixel_valid;
    reg [7:0] pixel_in;

    wire window_valid;

    wire [7:0] p00, p01, p02;
    wire [7:0] p10, p11, p12;
    wire [7:0] p20, p21, p22;

    integer i;
    integer j;
    integer valid_count;

    line_buffer_3x3 #(
        .IMG_WIDTH(IMG_WIDTH)
    ) uut (

        .clk(clk),
        .rst_n(rst_n),
        .pixel_valid(pixel_valid),
        .pixel_in(pixel_in),

        .window_valid(window_valid),

        .p00(p00), .p01(p01), .p02(p02),
        .p10(p10), .p11(p11), .p12(p12),
        .p20(p20), .p21(p21), .p22(p22)

    );

    // Clock generation

    always #5 clk = ~clk;

    // Main test

    initial begin

        clk = 0;
        rst_n = 0;
        pixel_valid = 0;
        pixel_in = 0;
        valid_count = 0;

        $dumpfile("line_buffer_3x3.vcd");
        $dumpvars(0, line_buffer_3x3_tb);

        $display("--------------------------------");
        $display(" LINE BUFFER 3x3 TEST STARTED");
        $display("--------------------------------");

        // Reset

        #20;
        rst_n = 1;

        // Send 8x5 image

        for (i = 0; i < 5; i = i + 1) begin

            for (j = 0; j < IMG_WIDTH; j = j + 1) begin

                @(negedge clk);

                pixel_valid = 1;
                pixel_in = i * IMG_WIDTH + j;

                @(posedge clk);
                #1;

                if (window_valid) begin

                    valid_count = valid_count + 1;

                    $display("\nWindow %0d", valid_count);

                    $display("%d %d %d",
                        p00, p01, p02);

                    $display("%d %d %d",
                        p10, p11, p12);

                    $display("%d %d %d",
                        p20, p21, p22);

                end

            end

        end

        @(negedge clk);
        pixel_valid = 0;

        #20;

        $display("\n--------------------------------");
        $display("VALID WINDOWS = %0d", valid_count);

        if (valid_count == 18)
            $display("TEST PASSED");
        else
            $display("TEST FAILED");

        $display("--------------------------------");

        $finish;

    end

endmodule