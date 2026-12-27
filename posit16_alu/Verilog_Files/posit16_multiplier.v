//=============================================================================
// POSIT16 Multiplier (combinational)
//=============================================================================

module posit16_multiplier (
    input  wire [15:0] a,
    input  wire [15:0] b,
    output reg  [15:0] y
);
    wire              za, na, sa, zb, nb, sb;
    wire signed [8:0] ea, eb;
    wire [23:0]       ma, mb;

    posit16_decode ua (.p_in(a), .zero(za), .nar(na), .sign(sa),
                       .scale(ea), .sig(ma));
    posit16_decode ub (.p_in(b), .zero(zb), .nar(nb), .sign(sb),
                       .scale(eb), .sig(mb));

    wire sign_mul = sa ^ sb;
    wire nar_r    = na || nb;

    // 24x24 -> 48-bit product; both operands are Q1.22, so MSB at 44 or 45
    wire [47:0] prod = ma * mb;

    reg [5:0] P;
    integer   j;
    always @(*) begin
        P = 6'd0;
        for (j = 47; j >= 0; j = j - 1)
            if (prod[j] && P == 6'd0)
                P = j[5:0];
    end

    // Shift right by (P - 22) to normalize MSB to bit 22
    wire [5:0] shift_right = P - 6'd22;
    wire [47:0] prod_shifted = prod >> shift_right;
    wire [23:0] sig_out = prod_shifted[23:0];

    // result_scale = ea + eb + P - 44
    wire signed [8:0] P_s = {3'b0, P};
    wire signed [8:0] scale_out = ea + eb + P_s - 9'sd44;

    wire is_zero_result = (prod == 48'd0);

    posit16_encode ue (
        .is_zero (is_zero_result),
        .is_nar  (nar_r),
        .sign_in (sign_mul),
        .scale_in(scale_out),
        .sig_in  (sig_out),
        .p_out   (y)
    );
endmodule