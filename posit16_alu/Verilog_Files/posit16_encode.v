//=============================================================================
// POSIT16 Encoder (es=2)
// Input : is_zero, is_nar, sign, scale (9-bit signed), sig (24-bit Q1.22)
// Output: 16-bit posit
// scale = regime*4 + exp, exp in [0,3]
//=============================================================================

module posit16_encode (
    input  wire               is_zero,
    input  wire               is_nar,
    input  wire               sign_in,
    input  wire signed [8:0]  scale_in,
    input  wire [23:0]        sig_in,
    output reg  [15:0]        p_out
);
    reg signed [7:0] regime;
    reg [1:0]  exp_f;
    reg [4:0]  k;
    reg [4:0]  pos;
    reg [14:0] mag_out;
    reg [5:0]  i;

    always @(*) begin
        if (is_nar) begin
            p_out = 16'h8000;
        end else if (is_zero) begin
            p_out = 16'h0000;
        end else begin
            regime  = scale_in >>> 2;
            exp_f   = scale_in[1:0];
            mag_out = 15'h0;

            if (regime >= 0) begin
                k   = regime + 1;
                pos = 14 - k;
                for (i = 0; i < 15; i = i + 1) begin
                    if (i < k)       mag_out[14 - i] = 1'b1;
                    else if (i == k) mag_out[14 - i] = 1'b0;
                end
            end else begin
                k   = (-regime);
                pos = 14 - k;
                for (i = 0; i < 15; i = i + 1) begin
                    if (i < k)       mag_out[14 - i] = 1'b0;
                    else if (i == k) mag_out[14 - i] = 1'b1;
                end
            end

            // Exponent bits (right after terminator)
            if (pos >= 1) mag_out[pos - 1] = exp_f[1];
            if (pos >= 2) mag_out[pos - 2] = exp_f[0];

            // Fraction bits: sig_in[21] is first fraction bit (sig_in[22] is implicit 1)
            for (i = 0; i < 12; i = i + 1) begin
                if (pos >= 3 + i)
                    mag_out[pos - 3 - i] = sig_in[21 - i];
            end

            p_out = {sign_in, mag_out};
        end
    end
endmodule