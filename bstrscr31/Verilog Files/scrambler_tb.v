`timescale 1ns / 1ps

module scrambler_tb;

    reg clk;
    reg rst;
    reg data_in;

    wire data_out;

    reg [3:0] expected_shift;
    reg expected_out;
    reg expected_feedback;

    integer i;
    integer pass_count;
    integer fail_count;

    reg [19:0] test_data;

    // Instantiate the scrambler
    scrambler uut (
        .clk     (clk),
        .rst     (rst),
        .data_in (data_in),
        .data_out(data_out)
    );

    // 10 ns clock period
    always #5 clk = ~clk;

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        data_in = 1'b0;

        expected_shift = 4'b0000;
        expected_out = 1'b0;

        pass_count = 0;
        fail_count = 0;

        // Twenty input bits, MSB first
        test_data = 20'b10110100101101001101;

        $display("======================================");
        $display("       SCRAMBLER VERIFICATION");
        $display("======================================");

        // Apply reset
        repeat (2) @(negedge clk);
        #1;
        rst = 1'b0;

        // Apply and verify each input bit
        for (i = 19; i >= 0; i = i - 1) begin

            data_in = test_data[i];

            // Wait for the rising edge
            @(posedge clk);

            // Calculate expected values from previous state
            expected_feedback =
                data_in ^ expected_shift[3] ^ expected_shift[0];

            expected_out = expected_feedback;
            expected_shift = {expected_shift[2:0], expected_feedback};

            // Allow nonblocking assignments to settle
            #1;

            if ((data_out === expected_out) &&
                (uut.shift_reg === expected_shift)) begin

                pass_count = pass_count + 1;

                $display(
                    "PASS | Bit=%b | Output=%b | Shift=%b",
                    data_in, data_out, uut.shift_reg
                );
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "FAIL | Bit=%b | Actual=%b | Expected=%b | Actual Shift=%b | Expected Shift=%b",
                    data_in, data_out, uut.shift_reg,
                    expected_out, expected_shift
                );
            end

            // Move input safely away from the sampling edge
            @(negedge clk);
        end

        $display("======================================");
        $display("TOTAL TESTS = %0d", pass_count + fail_count);
        $display("PASS         = %0d", pass_count);
        $display("FAIL         = %0d", fail_count);

        if (fail_count == 0)
            $display("FINAL RESULT : PASS");
        else
            $display("FINAL RESULT : FAIL");

        $display("======================================");

        $finish;
    end

    // Monitor all important signals
    initial begin
        $monitor(
            "Time=%0t | clk=%b | rst=%b | data_in=%b | feedback=%b | data_out=%b | shift_reg=%b",
            $time, clk, rst, data_in,
            uut.feedback, data_out, uut.shift_reg
        );
    end

endmodule