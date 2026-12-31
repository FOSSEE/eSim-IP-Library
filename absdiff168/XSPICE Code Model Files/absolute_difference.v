// --- absolute_difference.v ---

module absolute_difference (
    input  wire [7:0] A,
    input  wire [7:0] B,
    output wire [7:0] DIFF
);

    assign DIFF = (A >= B) ? (A - B) : (B - A);

endmodule


