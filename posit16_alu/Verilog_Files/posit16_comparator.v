//=============================================================================
// POSIT16 Comparator (combinational)
//=============================================================================

module posit16_comparator (
    input  wire [15:0] a,
    input  wire [15:0] b,
    output reg         gt,
    output reg         eq,
    output reg         lt
);
    wire              za, na, sa, zb, nb, sb;
    wire signed [8:0] ea, eb;
    wire [23:0]       ma, mb;

    posit16_decode ua (.p_in(a), .zero(za), .nar(na), .sign(sa),
                       .scale(ea), .sig(ma));
    posit16_decode ub (.p_in(b), .zero(zb), .nar(nb), .sign(sb),
                       .scale(eb), .sig(mb));

    always @(*) begin
        gt = 1'b0; eq = 1'b0; lt = 1'b0;

        if (na || nb) begin
            // NaR is unordered; leave all outputs 0
        end else if (za && zb) begin
            eq = 1'b1;
        end else if (za) begin
            if (sb) gt = 1'b1;  // 0 > -x
            else    lt = 1'b1;  // 0 < x
        end else if (zb) begin
            if (sa) lt = 1'b1;  // -x < 0
            else    gt = 1'b1;  // x > 0
        end else if (sa != sb) begin
            gt = ~sa;
            lt =  sa;
        end else if (sa == 1'b0) begin
            if      (ea > eb) gt = 1'b1;
            else if (ea < eb) lt = 1'b1;
            else if (ma > mb) gt = 1'b1;
            else if (ma < mb) lt = 1'b1;
            else              eq = 1'b1;
        end else begin
            if      (ea > eb) lt = 1'b1;
            else if (ea < eb) gt = 1'b1;
            else if (ma > mb) lt = 1'b1;
            else if (ma < mb) gt = 1'b1;
            else              eq = 1'b1;
        end
    end
endmodule