`timescale 1ns/1ps

module tb_cla_8bit;

    reg [7:0] A;
    reg [7:0] B;
    reg Cin;

    wire [7:0] SUM;
    wire Cout;

    reg [8:0] expected;
    integer i;
    integer errors;

    // Instantiate the CLA IP
    cla_8bit uut (
        .A(A),
        .B(B),
        .Cin(Cin),
        .SUM(SUM),
        .Cout(Cout)
    );

    // Check one test case
    task check_result;
        begin
            expected = {1'b0, A} + {1'b0, B} + Cin;
            #1;

            if ({Cout, SUM} !== expected) begin
                $display("FAIL: A=%h B=%h Cin=%b SUM=%h Cout=%b Expected=%h",
                         A, B, Cin, SUM, Cout, expected);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        errors = 0;
        A = 0;
        B = 0;
        Cin = 0;

        // Corner cases
        check_result();

        A = 8'hFF; B = 8'h01; Cin = 0;
        check_result();

        A = 8'hFF; B = 8'hFF; Cin = 1;
        check_result();

        A = 8'h55; B = 8'hAA; Cin = 0;
        check_result();

        A = 8'h0F; B = 8'h01; Cin = 1;
        check_result();

        // 1000 random test cases
        for (i = 0; i < 1000; i = i + 1) begin
            A = $random;
            B = $random;
            Cin = $random;
            check_result();
        end

        if (errors == 0)
            $display("FUNCTIONAL VERIFICATION PASSED: 1005 TESTS");
        else
            $display("FUNCTIONAL VERIFICATION FAILED: %0d ERRORS", errors);

        $finish;
    end

endmodule