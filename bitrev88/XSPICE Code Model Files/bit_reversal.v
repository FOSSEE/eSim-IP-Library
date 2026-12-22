// --- bit_reversal.v ---

module bit_reversal (
    input  wire [7:0] A,
    output wire [7:0] Y
);

    assign Y = {
        A[0], A[1], A[2], A[3],
        A[4], A[5], A[6], A[7]
    };

endmodule


