
`timescale 1ns / 1ps

module scrambler (
    input  wire clk,
    input  wire rst,
    input  wire data_in,
    output reg  data_out
);

    reg [3:0] shift_reg;
    wire feedback;

    // XOR feedback logic
    assign feedback = data_in ^ shift_reg[3] ^ shift_reg[0];

    // Scrambler operation
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 4'b1010;
            data_out  <= 1'b0;
        end
        else begin
            data_out  <= feedback;
            shift_reg <= {shift_reg[2:0], feedback};
        end
    end

endmodule
