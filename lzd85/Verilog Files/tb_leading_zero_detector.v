
`timescale 1ns/1ps

module tb_leading_zero_detector;

    reg  [7:0] A;
    wire [3:0] count;
    wire valid;

    integer errors;

    leading_zero_detector uut (
        .A(A),
        .count(count),
        .valid(valid)
    );

    task check_result;
        input [7:0] test_input;
        input [3:0] expected_count;
        input expected_valid;

        begin
            A = test_input;
            #10;

            if ((count !== expected_count) ||
                (valid !== expected_valid)) begin

                $display("FAIL: A=%b Count=%d Valid=%b Expected Count=%d Valid=%b",
                         A, count, valid,
                         expected_count, expected_valid);

                errors = errors + 1;
            end
            else begin
                $display("PASS: A=%b Count=%d Valid=%b",
                         A, count, valid);
            end
        end
    endtask

    initial begin
        errors = 0;

        check_result(8'b10000000, 4'd0, 1'b1);
        check_result(8'b01000000, 4'd1, 1'b1);
        check_result(8'b00100000, 4'd2, 1'b1);
        check_result(8'b00010000, 4'd3, 1'b1);
        check_result(8'b00001000, 4'd4, 1'b1);
        check_result(8'b00000100, 4'd5, 1'b1);
        check_result(8'b00000010, 4'd6, 1'b1);
        check_result(8'b00000001, 4'd7, 1'b1);
        check_result(8'b00000000, 4'd8, 1'b0);
        check_result(8'b11111111, 4'd0, 1'b1);
        check_result(8'b00001111, 4'd4, 1'b1);
        check_result(8'b00000111, 4'd5, 1'b1);

        if (errors == 0)
            $display("FUNCTIONAL VERIFICATION PASSED: 12 TESTS");
        else
            $display("FUNCTIONAL VERIFICATION FAILED: %0d ERRORS",
                     errors);

        $finish;
    end

endmodule
