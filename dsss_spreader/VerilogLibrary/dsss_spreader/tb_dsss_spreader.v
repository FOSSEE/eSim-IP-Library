`timescale 1ns/1ps

module dsss_spreader_tb;

    reg clk;
    reg reset;
    reg enable;
    reg data_in;
    reg data_valid;

    wire chip_out;
    wire chip_valid;

    integer errors;
    integer chip_total;

    reg [6:0] expected;

    dsss_spreader uut (
        .clk(clk),
        .reset(reset),
        .enable(enable),
        .data_in(data_in),
        .data_valid(data_valid),
        .chip_out(chip_out),
        .chip_valid(chip_valid)
    );

    always #5 clk = ~clk;

    task send_data;
        input data_bit;
        input [6:0] expected_chips;

        integer i;

        begin
            @(negedge clk);
            data_in = data_bit;
            data_valid = 1'b1;

            @(negedge clk);
            data_valid = 1'b0;

            for (i = 0; i < 7; i = i + 1) begin

                @(posedge clk);
                #1;

                if (chip_valid) begin

                    chip_total = chip_total + 1;

                    if (chip_out !== expected_chips[6-i]) begin
                        $display(
                            "FAIL: Bit=%b Chip=%0d Expected=%b Actual=%b",
                            data_bit, i, expected_chips[6-i], chip_out
                        );

                        errors = errors + 1;
                    end
                    else begin
                        $display(
                            "PASS: Bit=%b Chip=%0d Output=%b",
                            data_bit, i, chip_out
                        );
                    end

                end
                else begin
                    $display("FAIL: Missing chip at position %0d", i);
                    errors = errors + 1;
                end

            end
        end
    endtask

    initial begin

        clk = 0;
        reset = 1;
        enable = 0;
        data_in = 0;
        data_valid = 0;

        errors = 0;
        chip_total = 0;

        $dumpfile("dsss_spreader.vcd");
        $dumpvars(0, dsss_spreader_tb);

        #20;

        reset = 0;
        enable = 1;

        // Test 1: Input bit 1
        // 1 XOR 1110100 = 0001011

        send_data(1'b1, 7'b0001011);

        // Test 2: Input bit 0
        // 0 XOR 1110100 = 1110100

        send_data(1'b0, 7'b1110100);

        #20;

        $display("--------------------------------");
        $display("Total Chips : %0d", chip_total);
        $display("Total Errors: %0d", errors);

        if (chip_total == 14 && errors == 0)
            $display("PASS: DSSS SPREADER ALL TESTS PASSED");
        else
            $display("FAIL: DSSS SPREADER VERIFICATION FAILED");

        $display("--------------------------------");

        $finish;

    end

endmodule