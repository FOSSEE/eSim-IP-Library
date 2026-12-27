// kyber_mod_reduce.v
// Modular reduction for Kyber (q=3329)
// mode=0: Montgomery reduction (for butterfly multiplications)
// mode=1: Barrett reduction (for final normalization)
module kyber_mod_reduce (
    input  wire [11:0] a,
    input  wire [11:0] b,
    input  wire        mode,      
    output reg  [11:0] result
);

    wire [23:0] product = a * b;   // 24-bit product

    // Montgomery reduction
    wire [15:0] m_mont = (product[15:0] * 16'd3327) & 16'hFFFF;
    wire [39:0] t_mont = product + m_mont * 16'd3329;
    wire [23:0] t_mont_shift = t_mont[39:16];  // divide by R=2^16
    wire [11:0] mont_result = (t_mont_shift >= 24'd3329) ? (t_mont_shift - 24'd3329) : t_mont_shift;

    // Barrett reduction
    wire [35:0] q1_full = product * 16'd5039;   // mu=5039
    wire [11:0] q1 = q1_full[35:24];            // >> 24
    wire [23:0] r_full = product - q1 * 12'd3329;
    wire [11:0] barrett_result = (r_full >= 24'd3329) ? (r_full - 24'd3329) : r_full;

    always @(*) begin
        result = mode ? barrett_result : mont_result;
    end

endmodule