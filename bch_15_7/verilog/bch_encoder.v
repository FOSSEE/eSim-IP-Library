// -----------------------------------------------------------------------------
// BCH(15,7) systematic encoder, t = 2, g(x) = x^8 + x^7 + x^6 + x^4 + 1 (0x1D1)
// Codeword layout: cw[14:8] = data[6:0], cw[7:0] = parity (remainder of
// data(x)*x^8 divided by g(x)).
// Combinational core + registered output (1 clock latency).
// -----------------------------------------------------------------------------
module bch_encoder (
    input  wire        clk,
    input  wire        rst_n,      // active-low async reset
    input  wire        data_valid, // load new data
    input  wire [6:0]  data_in,
    output reg  [14:0] codeword,
    output reg         cw_valid
);

    localparam [7:0] G = 8'hD1;    // g(x) without the x^8 term

    // Bit-serial polynomial division written as a combinational loop
    function [7:0] calc_parity;
        input [6:0] d;
        integer i;
        reg [7:0] r;
        reg fb;
        begin
            r = 8'h00;
            for (i = 6; i >= 0; i = i - 1) begin
                fb = r[7] ^ d[i];
                r  = {r[6:0], 1'b0};
                if (fb) r = r ^ G;
            end
            calc_parity = r;
        end
    endfunction

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            codeword <= 15'd0;
            cw_valid <= 1'b0;
        end else begin
            cw_valid <= data_valid;
            if (data_valid)
                codeword <= {data_in, calc_parity(data_in)};
        end
    end

endmodule
