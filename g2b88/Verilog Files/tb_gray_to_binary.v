
`timescale 1ns/1ps

module tb_gray_to_binary;

    reg [7:0] G;
    wire [7:0] B;

    reg [7:0] expected;
    integer i;
    integer errors;

    // Instantiate the Gray-to-Binary IP
    gray_to_binary uut (
        .G(G),
        .B(B)
    );

    // Function to calculate expected binary output
    function [7:0] gray_to_binary_ref;
        input [7:0] gray;
        integer j;
        begin
            gray_to_binary_ref[7] = gray[7];

            for (j = 6; j >= 0; j = j - 1)
                gray_to_binary_ref[j] =
                    gray_to_binary_ref[j+1] ^ gray[j];
        end
    endfunction

    initial begin

        errors = 0;
        G = 0;

        // Test all 256 possible Gray code inputs
        for (i = 0; i < 256; i = i + 1) begin

            G = i;
            expected = gray_to_binary_ref(G);

            #1;

            if (B !== expected) begin
                $display("FAIL: G=%b B=%b Expected=%b",
                         G, B, expected);

                errors = errors + 1;
            end

        end

        if (errors == 0)
            $display("FUNCTIONAL VERIFICATION PASSED: 256 TESTS");
        else
            $display("FUNCTIONAL VERIFICATION FAILED: %0d ERRORS",
                     errors);

        $finish;

    end

endmodule
