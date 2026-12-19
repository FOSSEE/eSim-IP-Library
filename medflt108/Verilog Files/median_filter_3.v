`timescale 1ns / 1ps

module median_filter_3 (
    input wire clk,
    input wire rst,
    input wire [7:0] data_in,
    output reg [7:0] data_out
);

    // 3-stage delay line
    reg [7:0] reg_a, reg_b, reg_c;
    reg [7:0] median_val;

    // Sequential logic: Shift data through the registers
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            reg_a    <= 8'd0;
            reg_b    <= 8'd0;
            reg_c    <= 8'd0;
            data_out <= 8'd0;
        end else begin
            reg_c    <= data_in;       // Newest sample
            reg_b    <= reg_c;         // Middle sample
            reg_a    <= reg_b;         // Oldest sample
            data_out <= median_val;    // Output the computed median
        end
    end

    // Combinational logic: Determine the middle value
    always @(*) begin
        if ((reg_a >= reg_b && reg_a <= reg_c) || (reg_a >= reg_c && reg_a <= reg_b)) begin
            median_val = reg_a;
        end
        else if ((reg_b >= reg_a && reg_b <= reg_c) || (reg_b >= reg_c && reg_b <= reg_a)) begin
            median_val = reg_b;
        end
        else begin
            median_val = reg_c;
        end
    end

endmodule