

module tb_extension_unit;

    reg  [3:0] data_in;
    reg        mode;
    wire [7:0] data_out;

    reg [7:0] expected;

    integer test_count;
    integer errors;

    extension_unit uut (
        .data_in(data_in),
        .mode(mode),
        .data_out(data_out)
    );

    task check_result;
        input [3:0] test_data;
        input       test_mode;
        input [7:0] expected_data;

        begin
            data_in = test_data;
            mode = test_mode;
            expected = expected_data;

            #10;

            test_count = test_count + 1;

            if (data_out === expected) begin
                $display("PASS: MODE=%b INPUT=%b OUTPUT=%b",
                         mode, data_in, data_out);
            end
            else begin
                errors = errors + 1;
                $display("FAIL: MODE=%b INPUT=%b EXPECTED=%b ACTUAL=%b",
                         mode, data_in, expected, data_out);
            end
        end
    endtask

    initial begin

        test_count = 0;
        errors = 0;

        // Zero extension tests (mode = 0)
        check_result(4'b0000, 0, 8'b00000000);
        check_result(4'b0101, 0, 8'b00000101);
        check_result(4'b1011, 0, 8'b00001011);
        check_result(4'b1111, 0, 8'b00001111);
        check_result(4'b1000, 0, 8'b00001000);
        check_result(4'b0111, 0, 8'b00000111);

        // Sign extension tests (mode = 1)
        check_result(4'b0000, 1, 8'b00000000);
        check_result(4'b0101, 1, 8'b00000101);
        check_result(4'b1011, 1, 8'b11111011);
        check_result(4'b1111, 1, 8'b11111111);
        check_result(4'b1000, 1, 8'b11111000);
        check_result(4'b0111, 1, 8'b00000111);

        $display("------------------------------");
        $display("TOTAL TESTS = %d", test_count);
        $display("ERRORS      = %d", errors);

        if (errors == 0)
            $display("FUNCTIONAL VERIFICATION PASSED");
        else
            $display("FUNCTIONAL VERIFICATION FAILED");

        $finish;
    end

endmodule
