`timescale 1ns / 1ps
`default_nettype none

module iir_adder_tree #(
    parameter integer NUM_INPUTS = 5,
    parameter integer ACC_W      = 40
) (
    input  wire                        clk,
    input  wire                        rst_n,
    input  wire                        valid_in,
    input  wire [NUM_INPUTS*ACC_W-1:0] products,
    output wire signed [ACC_W-1:0]     sum_out,
    output wire                        valid_out
);

    // ------------------------------------------------------------------
    //  Unpack the flattened products bus
    // ------------------------------------------------------------------
    wire signed [ACC_W-1:0] p0 = products[0*ACC_W +: ACC_W];
    wire signed [ACC_W-1:0] p1 = products[1*ACC_W +: ACC_W];
    wire signed [ACC_W-1:0] p2 = products[2*ACC_W +: ACC_W];
    wire signed [ACC_W-1:0] p3 = products[3*ACC_W +: ACC_W];
    wire signed [ACC_W-1:0] p4 = products[4*ACC_W +: ACC_W];

    // ------------------------------------------------------------------
    //  Balanced binary tree (4 adders, depth 3)
    // ------------------------------------------------------------------
    wire signed [ACC_W-1:0] s01   = p0 + p1;
    wire signed [ACC_W-1:0] s23   = p2 + p3;
    wire signed [ACC_W-1:0] s0123 = s01 + s23;
    wire signed [ACC_W-1:0] sum_c = s0123 + p4;

    // ------------------------------------------------------------------
    //  Output pipeline register — 1-stage, gated by valid_in
    // ------------------------------------------------------------------
    reg signed [ACC_W-1:0] sum_reg;
    reg                    valid_reg;

    always @(posedge clk) begin
        if (!rst_n) begin
            sum_reg   <= {ACC_W{1'b0}};
            valid_reg <= 1'b0;
        end else begin
            if (valid_in)
                sum_reg <= sum_c;  
            valid_reg <= valid_in;
        end
    end

    assign sum_out   = sum_reg;
    assign valid_out = valid_reg;

endmodule

`default_nettype wire