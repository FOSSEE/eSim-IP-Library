//=============================================================================
// POSIT16 Adder / Subtractor (combinational)
//=============================================================================

module posit16_adder (
    input  wire [15:0] a,
    input  wire [15:0] b,
    input  wire        sub,
    output reg  [15:0] y
);
    wire              za, na, sa, zb, nb, sb;
    wire signed [8:0] ea, eb;
    wire [23:0]       ma, mb;

    posit16_decode ua (.p_in(a), .zero(za), .nar(na), .sign(sa),
                       .scale(ea), .sig(ma));
    posit16_decode ub (.p_in(b), .zero(zb), .nar(nb), .sign(sb),
                       .scale(eb), .sig(mb));

    wire sb_eff = sb ^ sub;
    wire nar_r  = na || nb;

    // Signed 25-bit significands
    wire signed [24:0] msa = sa     ? -$signed({1'b0, ma}) : $signed({1'b0, ma});
    wire signed [24:0] msb = sb_eff ? -$signed({1'b0, mb}) : $signed({1'b0, mb});

    wire signed [8:0] emax = (ea > eb) ? ea : eb;
    wire signed [8:0] sh_a_raw = emax - ea;
    wire signed [8:0] sh_b_raw = emax - eb;
    wire [5:0] sh_a = (sh_a_raw > 9'sd24) ? 6'd24 : sh_a_raw[5:0];
    wire [5:0] sh_b = (sh_b_raw > 9'sd24) ? 6'd24 : sh_b_raw[5:0];

    wire signed [24:0] a_al = msa >>> sh_a;
    wire signed [24:0] b_al = msb >>> sh_b;

    // 26-bit sum to prevent overflow
    wire signed [25:0] sum_26 = {a_al[24], a_al} + {b_al[24], b_al};
    wire               sum_sign = sum_26[25];
    wire [25:0]        sum_mag  = sum_sign ? (~sum_26 + 1'b1) : sum_26;

    // Find MSB position of magnitude
    reg [5:0] P;
    integer   j;
    always @(*) begin
        P = 6'd0;
        for (j = 25; j >= 0; j = j - 1)
            if (sum_mag[j] && P == 6'd0)
                P = j[5:0];
    end

    // Normalize to bit 22
    wire signed [6:0] norm_s = 7'sd22 - $signed({1'b0, P[4:0]});
    wire [6:0]        norm_amt = (norm_s >= 0) ? norm_s[6:0] : (-norm_s[6:0]);
    wire [25:0]       sum_shifted = (norm_s >= 0) ?
                                    (sum_mag << norm_amt[4:0]) :
                                    (sum_mag >> norm_amt[4:0]);
    wire [23:0]       sig_out = sum_shifted[23:0];

    wire signed [8:0] P_s = {3'b0, P};
    wire signed [8:0] scale_out = emax + P_s - 9'sd22;

    wire is_zero_result = (sum_mag == 26'd0);

    posit16_encode ue (
        .is_zero (is_zero_result),
        .is_nar  (nar_r),
        .sign_in (sum_sign),
        .scale_in(scale_out),
        .sig_in  (sig_out),
        .p_out   (y)
    );
endmodule