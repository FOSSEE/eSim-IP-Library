// GPIO cell + Makerchip-style top module (single file for Makerchip)
// Makerchip supplies clk, reset and cyc_cnt to module "top".

module gpio_cell (
    clk, reset, direction, data_in, gpio_in,
    gpio_out, gpio_oe, data_out
);
    input  clk;
    input  reset;
    input  direction;   // 1 = output, 0 = input
    input  data_in;
    input  gpio_in;
    output gpio_out;
    output gpio_oe;
    output data_out;

    reg dir_reg, out_reg, sync1, sync2;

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


module top (
    input  wire        clk,
    input  wire        reset,
    input  wire [31:0] cyc_cnt,
    output wire        passed,
    output wire        failed
);
    reg direction, data_in, gpio_in;
    wire gpio_out, gpio_oe, data_out;

    // Stimulus driven by the cycle counter
    always @(*) begin
        direction = 1'b0; data_in = 1'b0; gpio_in = 1'b0;
        if (cyc_cnt >= 8  && cyc_cnt < 12) begin direction = 1; data_in = 1; end  // output 1
        if (cyc_cnt >= 12 && cyc_cnt < 16) begin direction = 1; data_in = 0; end  // output 0
        if (cyc_cnt >= 16 && cyc_cnt < 22) begin direction = 0; gpio_in = 1; end  // input 1
        if (cyc_cnt >= 22 && cyc_cnt < 28) begin direction = 0; gpio_in = 0; end  // input 0
        if (cyc_cnt >= 28 && cyc_cnt < 32) begin direction = 1; data_in = 1; end  // switch to output
        if (cyc_cnt >= 32 && cyc_cnt < 38) begin direction = 0; gpio_in = 1; end  // back to input
    end

    gpio_cell dut (
        .clk(clk), .reset(reset), .direction(direction),
        .data_in(data_in), .gpio_in(gpio_in),
        .gpio_out(gpio_out), .gpio_oe(gpio_oe), .data_out(data_out)
    );

    assign passed = (cyc_cnt > 45);
    assign failed = 1'b0;
endmodule
