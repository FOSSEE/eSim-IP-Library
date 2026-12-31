`timescale 1ns / 1ps
`default_nettype none

module iir_delay_line #(
    parameter integer DEPTH     = 3,   // number of taps (>= 1)
    parameter integer WIDTH     = 16,  // bits per tap
    parameter integer COMB_TAP0 = 1    // 1 = tap 0 is combinational
) (
    input  wire                          clk,
    input  wire                          rst_n,
    input  wire                          valid_in,
    input  wire signed [WIDTH-1:0]       data_in,
    output wire        [DEPTH*WIDTH-1:0] data_out
);

    generate
        // ------------------------------------------------------------------
        //  Combinational tap 0 
        // ------------------------------------------------------------------
        if (COMB_TAP0) begin : g_comb
            assign data_out[0 +: WIDTH] = data_in;

            if (DEPTH > 1) begin : g_hist
                reg signed [WIDTH-1:0] hist [0:DEPTH-2];
                integer i;

                always @(posedge clk) begin
                    if (!rst_n) begin
                        for (i = 0; i <= DEPTH-2; i = i + 1)
                            hist[i] <= {WIDTH{1'b0}};
                    end else if (valid_in) begin
                        hist[0] <= data_in;
                        for (i = 1; i <= DEPTH-2; i = i + 1)
                            hist[i] <= hist[i-1];
                    end
                end

                genvar k;
                for (k = 0; k <= DEPTH-2; k = k + 1) begin : g_taps
                    assign data_out[(k+1)*WIDTH +: WIDTH] = hist[k];
                end
            end
        end
        // ------------------------------------------------------------------
        //  Pure registered shift register
        // ------------------------------------------------------------------
        else begin : g_reg
            reg signed [WIDTH-1:0] hist [0:DEPTH-1];
            integer i;

            always @(posedge clk) begin
                if (!rst_n) begin
                    for (i = 0; i < DEPTH; i = i + 1)
                        hist[i] <= {WIDTH{1'b0}};
                end else if (valid_in) begin
                    hist[0] <= data_in;
                    for (i = 1; i < DEPTH; i = i + 1)
                        hist[i] <= hist[i-1];
                end
            end

            genvar k;
            for (k = 0; k < DEPTH; k = k + 1) begin : g_taps
                assign data_out[k*WIDTH +: WIDTH] = hist[k];
            end
        end
    endgenerate

endmodule

`default_nettype wire