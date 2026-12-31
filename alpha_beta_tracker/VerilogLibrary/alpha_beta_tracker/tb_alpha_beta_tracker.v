`timescale 1ns/1ps

module tb_alpha_beta_tracker;

    reg clk;
    reg rst;
    reg valid_in;

    reg signed [15:0] measurement;

    wire valid_out;

    wire signed [15:0] position_est;
    wire signed [15:0] velocity_est;

    integer errors;

    // DUT Instantiation
    alpha_beta_tracker uut (

        .clk(clk),
        .rst(rst),
        .valid_in(valid_in),

        .measurement(measurement),

        .valid_out(valid_out),
        .position_est(position_est),
        .velocity_est(velocity_est)

    );

    // Clock generation: 10 ns
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Apply measurement
    task apply_measurement;
        input signed [15:0] value;

        begin
            @(negedge clk);
            measurement = value;
            valid_in = 1'b1;

            @(posedge clk);
            #1;

            $display(
                "TIME=%0t | MEAS=%0d | POSITION=%0d | VELOCITY=%0d | VALID=%b",
                $time,
                measurement,
                position_est,
                velocity_est,
                valid_out
            );

            if (!valid_out) begin
                $display("FAIL: Valid output not generated");
                errors = errors + 1;
            end

        end
    endtask

    // Main stimulus
    initial begin

        errors = 0;

        rst = 1'b1;
        valid_in = 1'b0;
        measurement = 16'sd0;

        $display("----------------------------------------");
        $display(" ALPHA-BETA TARGET TRACKER TESTBENCH");
        $display("----------------------------------------");

        // TEST 1: Reset
        repeat(2) @(posedge clk);
        #1;

        if (position_est == 0 && velocity_est == 0) begin
            $display("TEST 1 PASS: Reset");
        end
        else begin
            $display("TEST 1 FAIL: Reset");
            errors = errors + 1;
        end

        // Release reset
        @(negedge clk);
        rst = 1'b0;

        // TEST 2: First measurement
        apply_measurement(16'sd100);

        if (position_est == 100 && velocity_est == 0)
            $display("TEST 2 PASS: Initialization");
        else begin
            $display("TEST 2 FAIL: Initialization");
            errors = errors + 1;
        end

        // TEST 3: Increasing target position
        apply_measurement(16'sd110);

        if (position_est == 105 && velocity_est == 2)
            $display("TEST 3 PASS: Increasing position");
        else begin
            $display("TEST 3 FAIL: Increasing position");
            errors = errors + 1;
        end

        // TEST 4: Continuous tracking
        apply_measurement(16'sd120);

        if (position_est == 113 && velocity_est == 5)
            $display("TEST 4 PASS: Continuous tracking");
        else begin
            $display("TEST 4 FAIL: Continuous tracking");
            errors = errors + 1;
        end

        // TEST 5: Further tracking
        apply_measurement(16'sd130);

        if (position_est == 124 && velocity_est == 8)
            $display("TEST 5 PASS: Further tracking");
        else begin
            $display("TEST 5 FAIL: Further tracking");
            errors = errors + 1;
        end

        // TEST 6: Invalid measurement
        @(negedge clk);
        valid_in = 1'b0;

        @(posedge clk);
        #1;

        if (position_est == 124 && velocity_est == 8 && !valid_out)
            $display("TEST 6 PASS: Invalid measurement handling");
        else begin
            $display("TEST 6 FAIL: Invalid measurement handling");
            errors = errors + 1;
        end

        // TEST 7: Negative velocity
        // Reset tracker
        @(negedge clk);
        rst = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        rst = 1'b0;

        apply_measurement(16'sd200);
        apply_measurement(16'sd190);

        if (position_est == 195 && velocity_est == -3)
            $display("TEST 7 PASS: Decreasing position");
        else begin
            $display("TEST 7 FAIL: Decreasing position");
            errors = errors + 1;
        end

        // Final result
        @(negedge clk);
        valid_in = 1'b0;

        $display("----------------------------------------");

        if (errors == 0)
            $display("ALL TESTS PASSED SUCCESSFULLY");
        else
            $display("TESTS FAILED: %0d", errors);

        $display("----------------------------------------");

        $finish;

    end

endmodule