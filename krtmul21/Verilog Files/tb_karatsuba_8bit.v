`timescale 1ns / 1ps

module tb_karatsuba_8bit;

    reg signed [7:0] A;
    reg signed [7:0] B;
    wire signed [15:0] P;
    
    // Expected result for verification
    wire signed [15:0] expected_P;
    assign expected_P = A * B;
    
    integer error_count = 0;
    integer i, j;

    karatsuba_8bit uut (
        .A(A),
        .B(B),
        .P(P)
    );

    initial begin
        $display("Starting Karatsuba 8-bit Multiplier Testbench...");
        
        // Exhaustive test for 8-bit signed inputs
        for (i = -128; i <= 127; i = i + 1) begin
            for (j = -128; j <= 127; j = j + 1) begin
                A = i;
                B = j;
                #1; // Wait for combinational logic
                
                if (P !== expected_P) begin
                    $display("ERROR: A = %d, B = %d, Expected P = %d, Got P = %d", A, B, expected_P, P);
                    error_count = error_count + 1;
                end
            end
        end
        
        if (error_count == 0) begin
            $display("Test PASSED: All 65536 cases matched.");
        end else begin
            $display("Test FAILED with %d errors.", error_count);
        end
        
        $finish;
    end

endmodule
