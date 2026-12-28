`timescale 1ns / 1ps

module tb_mti_filter;

    reg clk;
    reg rst_n;
    reg enable;
    reg in_valid;

    reg signed [15:0] sample_in;

    wire out_valid;
    wire signed [16:0] sample_out;

    integer pass_count;
    integer fail_count;

    reg signed [16:0] saved_output;

    mti_filter uut(

        .clk(clk),
        .rst_n(rst_n),
        .enable(enable),
        .in_valid(in_valid),
        .sample_in(sample_in),
        .out_valid(out_valid),
        .sample_out(sample_out)

    );

    always #5 clk = ~clk;


    // FUNCTIONAL TEST TASK

    task check_output;

        input signed [15:0] data;
        input signed [16:0] expected;

        begin

            @(negedge clk);

            sample_in = data;
            enable = 1'b1;
            in_valid = 1'b1;

            @(posedge clk);

            #1;

            if (out_valid === 1'b1 &&
                sample_out === expected)
            begin

                $display(
                    "PASS: Input=%0d Output=%0d Expected=%0d",
                    data, sample_out, expected
                );

                pass_count = pass_count + 1;

            end

            else
            begin

                $display(
                    "FAIL: Input=%0d Output=%0d Expected=%0d",
                    data, sample_out, expected
                );

                fail_count = fail_count + 1;

            end

        end

    endtask


    // MAIN TEST SEQUENCE

    initial
    begin

        $dumpfile("mti_filter.vcd");
        $dumpvars(0, tb_mti_filter);

        clk = 0;
        rst_n = 0;
        enable = 0;
        in_valid = 0;
        sample_in = 0;

        pass_count = 0;
        fail_count = 0;
        saved_output = 0;


        // INITIAL RESET

        repeat(2) @(posedge clk);

        @(negedge clk);

        rst_n = 1;


        // TEST 1-10: BASIC FUNCTIONAL TESTING

        check_output(16'sd100, 17'sd100);

        check_output(16'sd100, 17'sd0);

        check_output(16'sd120, 17'sd20);

        check_output(16'sd80, -17'sd40);

        check_output(16'sd80, 17'sd0);

        check_output(16'sd0, -17'sd80);

        check_output(-16'sd50, -17'sd50);

        check_output(-16'sd50, 17'sd0);

        check_output(16'sd50, 17'sd100);

        check_output(16'sd0, -17'sd50);


        // TEST 11-13: EXTREME VALUE TESTING

        check_output(-16'sd32768, -17'sd32768);

        check_output(16'sd32767, 17'sd65535);

        check_output(-16'sd32768, -17'sd65535);


        // TEST 14: ASYNCHRONOUS RESET

        @(negedge clk);

        rst_n = 0;

        enable = 0;
        in_valid = 0;
        sample_in = 0;

        #1;

        if (sample_out === 17'sd0 &&
            uut.previous_sample === 16'sd0 &&
            out_valid === 1'b0)
        begin

            $display("PASS: Asynchronous reset verification");

            pass_count = pass_count + 1;

        end

        else
        begin

            $display("FAIL: Asynchronous reset verification");

            fail_count = fail_count + 1;

        end


        // HOLD RESET FOR TWO CLOCK CYCLES

        repeat(2) @(posedge clk);

        @(negedge clk);

        rst_n = 1;

        enable = 1;
        in_valid = 0;
        sample_in = 0;


        // WAIT ONE COMPLETE CLOCK CYCLE AFTER RESET

        @(posedge clk);

        #1;

        if (out_valid === 1'b0 &&
            uut.previous_sample === 16'sd0)
        begin

            $display("PASS: Reset release and idle verification");

        end

        else
        begin

            $display("WARNING: Reset release verification issue");

        end


        // TEST 15: FIRST SAMPLE AFTER RESET

        @(negedge clk);

        sample_in = 16'sd123;
        enable = 1;
        in_valid = 1;

        @(posedge clk);

        #1;

        if (out_valid === 1'b1 &&
            sample_out === 17'sd123 &&
            uut.previous_sample === 16'sd123)
        begin

            $display("PASS: First sample after reset");

            pass_count = pass_count + 1;

        end

        else
        begin

            $display(
                "FAIL: First sample after reset Output=%0d Expected=123",
                sample_out
            );

            fail_count = fail_count + 1;

        end


        // SAVE CURRENT OUTPUT

        saved_output = sample_out;


        // TEST 16: ENABLE DISABLED

        @(negedge clk);

        enable = 0;
        in_valid = 1;
        sample_in = 16'sd200;

        @(posedge clk);

        #1;

        if (out_valid === 1'b0 &&
            sample_out === saved_output &&
            uut.previous_sample === 16'sd123)
        begin

            $display("PASS: Enable disabled verification");

            pass_count = pass_count + 1;

        end

        else
        begin

            $display("FAIL: Enable disabled verification");

            fail_count = fail_count + 1;

        end


        // TEST 17: INVALID INPUT

        @(negedge clk);

        enable = 1;
        in_valid = 0;
        sample_in = 16'sd300;

        @(posedge clk);

        #1;

        if (out_valid === 1'b0 &&
            sample_out === saved_output &&
            uut.previous_sample === 16'sd123)
        begin

            $display("PASS: Invalid input verification");

            pass_count = pass_count + 1;

        end

        else

        begin

            $display("FAIL: Invalid input verification");

            fail_count = fail_count + 1;

        end


        // FINAL SUMMARY

        $display("");
        $display("================================");

        $display("MTI FILTER SIMULATION SUMMARY");

        $display("Total Tests = 17");

        $display("Passed = %0d", pass_count);

        $display("Failed = %0d", fail_count);

        $display("================================");

        if (pass_count == 17 && fail_count == 0)

            $display("MTI FILTER TEST PASSED");

        else

            $display("MTI FILTER TEST FAILED");

        $finish;

    end

endmodule