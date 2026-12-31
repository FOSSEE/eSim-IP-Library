`timescale 1ns/1ps
// 1-bit GPIO cell - only 8 ports, small enough for a KiCad/eSim symbol
// direction = 1 -> output pin, direction = 0 -> input pin
module gpio_cell (
    clk,
    reset,
    direction,
    data_in,
    gpio_in,
    gpio_out,
    gpio_oe,
    data_out
);
    input  clk;
    input  reset;       // active high, synchronous
    input  direction;   // 1 = output, 0 = input
    input  data_in;     // value driven in output mode
    input  gpio_in;     // external pin value
    output gpio_out;    // value driven to the pin
    output gpio_oe;     // output enable
    output data_out;    // value read in input mode

    reg dir_reg;
    reg out_reg;
    reg sync1;
    reg sync2;

    always @(posedge clk) begin
        if (reset) begin
            dir_reg <= 1'b0;
            out_reg <= 1'b0;
            sync1   <= 1'b0;
            sync2   <= 1'b0;
        end else begin
            dir_reg <= direction;
            out_reg <= data_in;
            sync1   <= gpio_in;
            sync2   <= sync1;
        end
    end

    assign gpio_oe  = dir_reg;
    assign gpio_out = out_reg & dir_reg;
    assign data_out = sync2 & ~dir_reg;

endmodule
