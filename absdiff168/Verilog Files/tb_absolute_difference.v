
`timescale 1ns/1ps

module tb_absolute_difference;

    reg  [7:0] A;
    reg  [7:0] B;
    wire [7:0] DIFF;

    reg  [7:0] expected;
    integer errors;

    absolute_difference uut (
        .A(A),
        .B(B),
        .DIFF(DIFF)
    );

    task check_result;
        input [7:0] test_A;
        input [7:0] test_B;
        input [7:0] expected_diff;

        begin
            A = test_A;
            B = test_B;
            expected = expected_diff;
            #10;

            if (DIFF !== expected) begin
                $display("FAIL: A=%d B=%d DIFF=%d Expected=%d",
                         A, B, DIFF, expected);
                errors = errors + 1;
            end
            else begin
                $display("PASS: A=%d B=%d DIFF=%d",
                         A, B, DIFF);
            end
        end
    endtask

    initial begin
        errors = 0;

        check_result(8'd10, 8'd6, 8'd4);
        check_result(8'd6, 8'd10, 8'd4);
        check_result(8'd15, 8'd5, 8'd10);
        check_result(8'd5, 8'd5, 8'd0);
        check_result(8'd255, 8'd0, 8'd255);
        check_result(8'd0, 8'd255, 8'd255);
        check_result(8'd100, 8'd40, 8'd60);
        check_result(8'd40, 8'd100, 8'd60);
        check_result(8'd200, 8'd150, 8'd50);
        check_result(8'd1, 8'd0, 8'd1);
        check_result(8'd0, 8'd0, 8'd0);
        check_result(8'd128, 8'd127, 8'd1);

        if (errors == 0)
            $display("FUNCTIONAL VERIFICATION PASSED: 12 TESTS");
        else
            $display("FUNCTIONAL VERIFICATION FAILED: %0d ERRORS",
                     errors);

        $finish;
    end

endmodule
