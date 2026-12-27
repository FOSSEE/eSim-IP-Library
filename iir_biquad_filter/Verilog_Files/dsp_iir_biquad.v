`timescale 1ns / 1ps
`default_nettype none

module dsp_iir_biquad (
    input  wire         clk,
    input  wire         rst_n,

    // Coefficient write port (runtime reload)
    input  wire         coeff_wr_en,
    input  wire [2:0]   coeff_wr_addr,
    input  wire [15:0]  coeff_wr_data,

    // Sample data path
    input  wire         sample_valid,
    input  wire [15:0]  sample_in,

    output wire         sample_out_valid,
    output wire [15:0]  sample_out
);

    localparam integer WIDTH = 16;
    localparam integer ACC_W = 40;

    // ------------------------------------------------------------------
    //  Internal buses 
    // ------------------------------------------------------------------
    wire [5*WIDTH-1:0]      coeff_bus;   // {a2,a1,b2,b1,b0}
    wire [3*WIDTH-1:0]      x_bus;       // {x[n-2], x[n-1], x[n]}
    wire [2*WIDTH-1:0]      y_bus;       // {y[n-2], y[n-1]}
    wire [5*ACC_W-1:0]      prod_bus;    // five Q2.30 products

    wire signed [ACC_W-1:0] acc;         // Q2.30 sum from adder tree
    wire                    acc_valid;

    wire signed [WIDTH-1:0] y_new;       // Q1.15 saturated, combinational

    // ------------------------------------------------------------------
    //  1. Coefficient memory
    // ------------------------------------------------------------------
    iir_coeff_memory #(
        .NUM_COEFF(5), .WIDTH(16), .ADDR_W(3)
    ) u_coeff_mem (
        .clk       (clk),
        .rst_n     (rst_n),
        .wr_en     (coeff_wr_en),
        .wr_addr   (coeff_wr_addr),
        .wr_data   (coeff_wr_data),
        .coeff_out (coeff_bus)
    );

    // ------------------------------------------------------------------
    //  2. X delay line
    // ------------------------------------------------------------------
    iir_delay_line #(
        .DEPTH(3), .WIDTH(16), .COMB_TAP0(1)
    ) u_x_delay (
        .clk      (clk),
        .rst_n    (rst_n),
        .valid_in (sample_valid),
        .data_in  (sample_in),
        .data_out (x_bus)
    );

    // ------------------------------------------------------------------
    //  3. Y delay line 
    // ------------------------------------------------------------------
    iir_delay_line #(
        .DEPTH(2), .WIDTH(16), .COMB_TAP0(1)
    ) u_y_delay (
        .clk      (clk),
        .rst_n    (rst_n),
        .valid_in (acc_valid),
        .data_in  (y_new),
        .data_out (y_bus)
    );

    // ------------------------------------------------------------------
    //  4. Multiplier array 
    // ------------------------------------------------------------------
    iir_multiplier_array #(
        .WIDTH(16), .ACC_W(40), .X_TAPS(3), .Y_TAPS(2)
    ) u_mult_array (
        .x_hist   (x_bus),
        .y_hist   (y_bus),
        .coeff    (coeff_bus),
        .products (prod_bus)
    );

    // ------------------------------------------------------------------
    //  5. Adder tree (40-bit accumulator, 1-stage output pipeline)
    // ------------------------------------------------------------------
    iir_adder_tree #(
        .NUM_INPUTS(5), .ACC_W(40)
    ) u_adder_tree (
        .clk       (clk),
        .rst_n     (rst_n),
        .valid_in  (sample_valid),
        .products  (prod_bus),
        .sum_out   (acc),
        .valid_out (acc_valid)
    );

    // ------------------------------------------------------------------
    //  6. Output stage: Saturation is the ONLY saturation in the design.
    // ------------------------------------------------------------------
    wire signed [ACC_W-1:0] shifted = acc >>> 15;

    assign y_new =
        (shifted >  40'sd32767)  ?  16'sd32767  :
        (shifted < -40'sd32768)  ? -16'sd32768  :
        shifted[WIDTH-1:0];

    // ------------------------------------------------------------------
    //  7. Output register (2nd pipeline stage)
    // ------------------------------------------------------------------
    reg signed [WIDTH-1:0] sample_out_reg;
    reg                    sample_out_valid_reg;

    always @(posedge clk) begin
        if (!rst_n) begin
            sample_out_reg       <= {WIDTH{1'b0}};
            sample_out_valid_reg <= 1'b0;
        end else begin
            sample_out_reg       <= y_new;
            sample_out_valid_reg <= acc_valid;
        end
    end

    assign sample_out       = sample_out_reg;
    assign sample_out_valid = sample_out_valid_reg;

endmodule

`default_nettype wire