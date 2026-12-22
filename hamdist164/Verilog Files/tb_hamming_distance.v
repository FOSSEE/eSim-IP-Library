`timescale 1ns/1ps

module tb_hamming_distance;

    reg [7:0] A;
    reg [7:0] B;

    wire [3:0] HD;

    reg [3:0] expected;
    integer i, j;
    integer errors;

    // Instantiate the Hamming Distance IP
    hamming_distance uut (
        .A(A),
        .B(B),
        .HD(HD)
    );

    // Reference function
    function [3:0] hamming_ref;
        input [7:0] a;
        input [7:0] b;
        integer k;
        begin
            hamming_ref = 4'b0000;

            for (k = 0; k < 8; k = k + 1) begin
                hamming_ref =
                    hamming_ref + {3'b000, (a[k] ^ b[k])};
            end
        end
    endfunction

    initial begin

        errors = 0;
        A = 0;
        B = 0;

        // Test all 65,536 input combinations
        for (i = 0; i < 256; i = i + 1) begin
            for (j = 0; j < 256; j = j + 1) begin

                A = i;
                B = j;

                expected = hamming_ref(A, B);

                #1;

                if (HD !== expected) begin
                    $display("FAIL: A=%b B=%b HD=%d Expected=%d",
                             A, B, HD, expected);

                    errors = errors + 1;
                end

            end
        end

        if (errors == 0)
            $display("FUNCTIONAL VERIFICATION PASSED: 65536 TESTS");
        else
            $display("FUNCTIONAL VERIFICATION FAILED: %0d ERRORS",
                     errors);

        $finish;

    end

endmodule
