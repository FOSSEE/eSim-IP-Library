// -----------------------------------------------------------------------------
// Error locator: maps syndrome -> 15-bit error pattern.
// BCH(15,7) has d_min = 5, so every error pattern of weight <= 2
// (1 + 15 + 105 = 121 patterns) has a UNIQUE syndrome. The table is generated
// by constant-folding loops at synthesis time (no manual ROM needed).
//   err_found = 1 : correctable pattern found (0, 1 or 2 errors)
//   err_found = 0 : more than 2 errors -> uncorrectable
// -----------------------------------------------------------------------------
module bch_error_locator (
    input  wire [7:0]  syndrome,
    output reg  [14:0] err_pattern,
    output reg         err_found,
    output reg  [1:0]  err_count
);

    localparam [7:0] G = 8'hD1;

    // syndrome of an arbitrary 15-bit pattern
    function [7:0] syn_of;
        input [14:0] e;
        integer i;
        reg [7:0] s;
        reg fb;
        begin
            s = 8'h00;
            for (i = 14; i >= 0; i = i - 1) begin
                fb = s[7] ^ e[i];
                s  = {s[6:0], 1'b0};
                if (fb) s = s ^ G;
            end
            syn_of = s;
        end
    endfunction

    integer i, j;
    reg [14:0] cand;

    always @(*) begin
        err_pattern = 15'd0;
        err_found   = 1'b0;
        err_count   = 2'd0;

        if (syndrome == 8'h00) begin
            err_found = 1'b1;               // no error
        end else begin
            // single-bit errors
            for (i = 0; i < 15; i = i + 1) begin
                cand = 15'd1 << i;
                if (syn_of(cand) == syndrome) begin
                    err_pattern = cand;
                    err_found   = 1'b1;
                    err_count   = 2'd1;
                end
            end
            // double-bit errors
            for (i = 0; i < 15; i = i + 1) begin
                for (j = i + 1; j < 15; j = j + 1) begin
                    cand = (15'd1 << i) | (15'd1 << j);
                    if (syn_of(cand) == syndrome) begin
                        err_pattern = cand;
                        err_found   = 1'b1;
                        err_count   = 2'd2;
                    end
                end
            end
        end
    end

endmodule
