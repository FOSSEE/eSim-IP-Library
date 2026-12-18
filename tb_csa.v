
`timescale 1ns/1ps

module tb_csa;

  reg [7:0] A, B, C;
  wire [7:0] SUM, CARRY;
  integer i;
  integer errors;

  csa uut (
    .A(A),
    .B(B),
    .C(C),
    .SUM(SUM),
    .CARRY(CARRY)
  );

  task check_result;
    reg [7:0] expected_sum;
    reg [7:0] expected_carry;
    begin
      #1;
      expected_sum = A ^ B ^ C;
      expected_carry = (A & B) | (B & C) | (A & C);

      if ((SUM !== expected_sum) ||
          (CARRY !== expected_carry)) begin
        $display("FAIL: A=%h B=%h C=%h SUM=%h CARRY=%h",
                 A, B, C, SUM, CARRY);
        errors = errors + 1;
      end
    end
  endtask

  initial begin
    errors = 0;

    A = 8'h00; B = 8'h00; C = 8'h00;
    check_result;

    A = 8'hFF; B = 8'hFF; C = 8'hFF;
    check_result;

    A = 8'h01; B = 8'h01; C = 8'h00;
    check_result;

    A = 8'hAA; B = 8'h55; C = 8'h0F;
    check_result;

    for (i = 0; i < 40; i = i + 1) begin
      A = $random;
      B = $random;
      C = $random;
      check_result;
    end

    if (errors == 0)
      $display("FUNCTIONAL VERIFICATION PASSED: 44 TESTS");
    else
      $display("FUNCTIONAL VERIFICATION FAILED: %0d ERRORS", errors);

    $finish;
  end

endmodule
