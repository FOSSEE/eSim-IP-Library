`timescale 1ns/1ps
// 3-bit Thermometer-to-Binary Encoder with Bubble-Error Detection
// Ones-count architecture provides inherent single-bubble suppression.
module therm_to_bin_3b (
    input  wire       clk,
    input  wire       rst,
    input  wire [6:0] therm,
    output reg  [2:0] bin_out,
    output reg        bubble_err
);
    wire [2:0] ones_cnt;
    assign ones_cnt = therm[0] + therm[1] + therm[2] + therm[3]
                    + therm[4] + therm[5] + therm[6];

    // A valid thermometer code never has a '0' below a '1'
    wire bubble_det = (therm[1] & ~therm[0]) | (therm[2] & ~therm[1]) |
                      (therm[3] & ~therm[2]) | (therm[4] & ~therm[3]) |
                      (therm[5] & ~therm[4]) | (therm[6] & ~therm[5]);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            bin_out    <= 3'd0;
            bubble_err <= 1'b0;
        end else begin
            bin_out    <= ones_cnt;
            bubble_err <= bubble_det;
        end
    end
endmodule
