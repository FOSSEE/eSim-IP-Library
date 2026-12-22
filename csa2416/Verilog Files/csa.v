// --- csa.v ---

module csa (
    input wire [7:0] A,
    input wire [7:0] B,
    input wire [7:0] C,
    output wire [7:0] SUM,
    output wire [7:0] CARRY
);

    assign SUM   = A ^ B ^ C;
    assign CARRY = (A & B) | (B & C) | (A & C);

endmodule


