// --- hamming_distance.v ---

module hamming_distance (
    input  wire [7:0] A,
    input  wire [7:0] B,
    output wire [3:0] HD
);

    wire [7:0] xor_result;

    assign xor_result = A ^ B;

    assign HD = xor_result[0] +
                xor_result[1] +
                xor_result[2] +
                xor_result[3] +
                xor_result[4] +
                xor_result[5] +
                xor_result[6] +
                xor_result[7];

endmodule


