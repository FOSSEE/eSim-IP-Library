`timescale 1ns / 1ps
`default_nettype none

module iir_multiplier_array #(
    parameter integer WIDTH  = 16,   // Q1.15 sample/coefficient width
    parameter integer ACC_W  = 40,   // accumulator width
    parameter integer X_TAPS = 3,    // forward taps (b0,b1,b2)
    parameter integer Y_TAPS = 2     // feedback taps (a1,a2)
) (
    input  wire [X_TAPS*WIDTH-1:0]          x_hist,
    input  wire [Y_TAPS*WIDTH-1:0]          y_hist,
    input  wire [(X_TAPS+Y_TAPS)*WIDTH-1:0] coeff,
    output wire [(X_TAPS+Y_TAPS)*ACC_W-1:0] products
);

    genvar k;

    // ------------------------------------------------------------------
    //  Forward path: b0·x[n] + b1·x[n-1] + b2·x[n-2]
    // ------------------------------------------------------------------
    generate
        for (k = 0; k < X_TAPS; k = k + 1) begin : g_fwd
            wire signed [WIDTH-1:0]     xk;
            wire signed [WIDTH-1:0]     ck;
            wire signed [2*WIDTH-1:0]   prod32;

            assign xk     = x_hist[k*WIDTH +: WIDTH];
            assign ck     = coeff [k*WIDTH +: WIDTH];
            assign prod32 = xk * ck;                // Q2.30, 32-bit signed

            // Sign-extend to ACC_W
            assign products[k*ACC_W +: ACC_W] =
                {{(ACC_W-2*WIDTH){prod32[2*WIDTH-1]}}, prod32};
        end

        // --------------------------------------------------------------
        //  Feedback path: −a1·y[n-1] − a2·y[n-2]
        //  Negate AFTER sign-extension so 0x8000×0x8000 → +1.0 is safe:
        //  the +1.0 product (0x40000000) sign-extends to 0x0040000000,
        //  and its negation 0xFFC0000000 fits cleanly in 40 bits.
        // --------------------------------------------------------------
        for (k = 0; k < Y_TAPS; k = k + 1) begin : g_fb
            wire signed [WIDTH-1:0]   yk;
            wire signed [WIDTH-1:0]   ck;
            wire signed [2*WIDTH-1:0] prod32;
            wire signed [ACC_W-1:0]   prod_ext;

            assign yk       = y_hist[k*WIDTH +: WIDTH];
            assign ck       = coeff[(X_TAPS+k)*WIDTH +: WIDTH];
            assign prod32   = yk * ck;
            assign prod_ext = {{(ACC_W-2*WIDTH){prod32[2*WIDTH-1]}}, prod32};

            assign products[(X_TAPS+k)*ACC_W +: ACC_W] = -prod_ext;
        end
    endgenerate

endmodule

`default_nettype wire