module csa (
    input [7:0] A,
    input [7:0] B,
    input [7:0] C,
    output [7:0] SUM,
    output [7:0] CARRY
);

assign SUM = A ^ B ^ C;

assign CARRY = ((A & B) | (B & C) | (A & C)) << 1;

endmodule