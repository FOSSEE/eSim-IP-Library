`timescale 1ns/1ps

module tb_cfar_ca_detector;

    reg clk;
    reg rst;
    reg enable;

    reg [7:0] cut;

    reg [7:0] train0;
    reg [7:0] train1;
    reg [7:0] train2;
    reg [7:0] train3;
    reg [7:0] train4;
    reg [7:0] train5;
    reg [7:0] train6;
    reg [7:0] train7;

    wire detection;
    wire valid;

    wire [10:0] noise_sum;
    wire [11:0] threshold;

    integer pass_count;
    integer fail_count;

    cfar_ca_detector DUT (
        .clk(clk),
        .rst(rst),
        .enable(enable),

        .cut(cut),

        .train0(train0),
        .train1(train1),
        .train2(train2),
        .train3(train3),
        .train4(train4),
        .train5(train5),
        .train6(train6),
        .train7(train7),

        .detection(detection),
        .valid(valid),
        .noise_sum(noise_sum),
        .threshold(threshold)
    );

    always #5 clk = ~clk;

    task check_result;
        input expected;
        input [8*40-1:0] test_name;

        begin
            @(posedge clk);
            #1;

            if (detection === expected && valid === 1'b1) begin
                $display("PASS: %0s | Detection=%b | Noise=%d | Threshold=%d",
                         test_name, detection, noise_sum, threshold);
                pass_count = pass_count + 1;
            end
            else begin
                $display("FAIL: %0s | Expected=%b | Actual=%b | Valid=%b",
                         test_name, expected, detection, valid);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin

        $dumpfile("cfar_ca_detector.vcd");
        $dumpvars(0, tb_cfar_ca_detector);

        clk = 0;
        rst = 1;
        enable = 0;

        cut = 0;

        train0 = 0;
        train1 = 0;
        train2 = 0;
        train3 = 0;
        train4 = 0;
        train5 = 0;
        train6 = 0;
        train7 = 0;

        pass_count = 0;
        fail_count = 0;

        // Reset
        #12;
        rst = 0;

        // TEST 1: Strong target detection
        enable = 1;
        cut = 100;

        train0 = 10;
        train1 = 10;
        train2 = 10;
        train3 = 10;
        train4 = 10;
        train5 = 10;
        train6 = 10;
        train7 = 10;

        check_result(1'b1, "Strong Target");

        // TEST 2: Weak target rejection
        cut = 15;
        check_result(1'b0, "Weak Target");

        // TEST 3: Noise-only condition
        cut = 20;

        train0 = 20;
        train1 = 20;
        train2 = 20;
        train3 = 20;
        train4 = 20;
        train5 = 20;
        train6 = 20;
        train7 = 20;

        check_result(1'b0, "Noise Only");

        // TEST 4: Threshold boundary
        cut = 40;

        train0 = 20;
        train1 = 20;
        train2 = 20;
        train3 = 20;
        train4 = 20;
        train5 = 20;
        train6 = 20;
        train7 = 20;

        check_result(1'b0, "Threshold Equality");

        // TEST 5: Above threshold
        cut = 41;
        check_result(1'b1, "Above Threshold");

        // TEST 6: Enable disabled
        enable = 0;
        @(posedge clk);
        #1;

        if (valid === 1'b0) begin
            $display("PASS: Enable Disabled");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Enable Disabled");
            fail_count = fail_count + 1;
        end

        // TEST 7: Reset operation
        rst = 1;
        #1;

        if (detection === 1'b0 &&
            valid === 1'b0 &&
            noise_sum === 11'd0 &&
            threshold === 12'd0) begin

            $display("PASS: Reset Operation");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Reset Operation");
            fail_count = fail_count + 1;
        end

        #10;

        $display("--------------------------------");
        $display("CFAR CA DETECTOR TEST SUMMARY");
        $display("TOTAL PASS: %0d", pass_count);
        $display("TOTAL FAIL: %0d", fail_count);
        $display("--------------------------------");

        $finish;

    end

endmodule