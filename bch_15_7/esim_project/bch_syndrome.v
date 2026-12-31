// -----------------------------------------------------------------------------
// Syndrome calculator: s(x) = r(x) mod g(x), g(x) = x^8+x^7+x^6+x^4+1
// s == 0  <=> received word is a valid codeword
// Purely combinational.
// -----------------------------------------------------------------------------
module bch_syndrome (
    input  wire [14:0] rx,
    output wire [7:0]  syndrome
);

    localparam [7:0] G = 8'hD1;

    function [7:0] calc_syn;
        input [14:0] r;
        integer i;
        reg [7:0] s;
        reg fb;
        begin
            s = 8'h00;
            for (i = 14; i >= 0; i = i - 1) begin
                fb = s[7] ^ r[i];
                s  = {s[6:0], 1'b0};
                if (fb) s = s ^ G;
            end
            calc_syn = s;
        end
    endfunction

    assign syndrome = calc_syn(rx);

endmodule
