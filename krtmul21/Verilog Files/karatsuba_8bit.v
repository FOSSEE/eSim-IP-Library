module karatsuba_8bit (
    input wire signed [7:0] A,
    input wire signed [7:0] B,
    output wire signed [15:0] P
);

    wire sign_A;
    wire sign_B;
    wire sign_P;
    wire [7:0] abs_A;
    wire [7:0] abs_B;
    wire [15:0] P_unsigned;

    assign sign_A = A[7];
    assign sign_B = B[7];
    assign sign_P = sign_A ^ sign_B;

    // Convert to absolute value for magnitude multiplication
    assign abs_A = sign_A ? (~A + 1'b1) : A;
    assign abs_B = sign_B ? (~B + 1'b1) : B;

    // Split inputs into upper and lower 4 bits
    wire [3:0] A1, A0, B1, B0;
    assign A1 = abs_A[7:4];
    assign A0 = abs_A[3:0];
    assign B1 = abs_B[7:4];
    assign B0 = abs_B[3:0];

    // Karatsuba intermediate values
    wire [7:0] z2, z0;
    wire [4:0] sum_A, sum_B;
    wire [9:0] z1_prod;
    wire [9:0] z1;

    // Base multiplications (4-bit and 5-bit)
    assign z2 = A1 * B1;
    assign z0 = A0 * B0;
    
    assign sum_A = A1 + A0;
    assign sum_B = B1 + B0;
    
    assign z1_prod = sum_A * sum_B;
    
    // z1 = (A1 + A0) * (B1 + B0) - z2 - z0
    assign z1 = z1_prod - z2 - z0;

    // Combine results: P_unsigned = z2 * 2^8 + z1 * 2^4 + z0
    assign P_unsigned = ({z2, 8'd0}) + ({z1, 4'd0}) + z0;

    // Apply the sign to the final product
    assign P = sign_P ? (~P_unsigned + 1'b1) : P_unsigned;

endmodule
