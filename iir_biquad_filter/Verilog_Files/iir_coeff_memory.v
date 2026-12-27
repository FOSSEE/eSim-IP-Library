`timescale 1ns / 1ps
`default_nettype none

module iir_coeff_memory #(
    parameter integer NUM_COEFF = 5,    // number of coefficients (b0,b1,b2,a1,a2)
    parameter integer WIDTH     = 16,   // bits per coefficient
    parameter integer ADDR_W    = 3     // width of wr_addr (>= $clog2(NUM_COEFF))
) (
    input  wire                            clk,
    input  wire                            rst_n,
    input  wire                            wr_en,
    input  wire [ADDR_W-1:0]               wr_addr,
    input  wire signed [WIDTH-1:0]         wr_data,
    output wire [NUM_COEFF*WIDTH-1:0]      coeff_out
);

    // Address bound for legal writes. Zero-extended to ADDR_W.
    localparam [ADDR_W-1:0] ADDR_MAX = NUM_COEFF[ADDR_W-1:0];

    reg signed [WIDTH-1:0] mem [0:NUM_COEFF-1];
    integer i;

    // ------------------------------------------------------------------
    //  Write port (synchronous, with reset)
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (!rst_n) begin
            for (i = 0; i < NUM_COEFF; i = i + 1)
                mem[i] <= {WIDTH{1'b0}};
        end else if (wr_en && (wr_addr < ADDR_MAX)) begin
            mem[wr_addr] <= wr_data;
        end
    end

    // ------------------------------------------------------------------
    //  Flattened read bus
    // ------------------------------------------------------------------
    genvar k;
    generate
        for (k = 0; k < NUM_COEFF; k = k + 1) begin : g_unpack
            assign coeff_out[k*WIDTH +: WIDTH] = mem[k];
        end
    endgenerate

endmodule

`default_nettype wire