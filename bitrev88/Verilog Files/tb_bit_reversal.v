
`timescale 1ns/1ps

module tb_bit_reversal;

    reg  [7:0] A;
    wire [7:0] Y;
    integer errors;

    bit_reversal uut (
        .A(A),
        .Y(Y)
    );

    task check_result;
        input [7:0] test_input;
        input [7:0] expected_output;
        begin
            A = test_input;
            #10;
            if (Y !== expected_output) begin
                $display("FAIL: A=%b Y=%b Expected=%b",
                         A, Y, expected_output);
                errors = errors + 1;
            end
            else begin
                $display("PASS: A=%b Y=%b", A, Y);
            end
        end
    endtask

    initial begin
        errors = 0;

        check_result(8'b00000000, 8'b00000000);
        check_result(8'b00000001, 8'b10000000);
        check_result(8'b10000000, 8'b00000001);
        check_result(8'b10101010, 8'b01010101);
        check_result(8'b10010110, 8'b01101001);
        check_result(8'b11110000, 8'b00001111);
        check_result(8'b11111111, 8'b11111111);

        if (errors == 0)
            $display("FUNCTIONAL VERIFICATION PASSED: 7 TESTS");
        else
            $display("FUNCTIONAL VERIFICATION FAILED: %0d ERRORS",
                     errors);

        $finish;
    end

endmodule
