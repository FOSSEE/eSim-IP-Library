`timescale 1ns/1ps
module tree_plru_4way (
    input wire clk,
    input wire rst,

    input wire access_valid,
    input wire [1:0] access_way,

    input wire replace_valid,

    output reg [1:0] victim_way,
    output wire victim_valid,

    output reg [2:0] tree_state
);

    reg [2:0] next_state;

    // Update PLRU bits after a way is accessed
    always @(*) begin
        next_state = tree_state;

        if (access_valid) begin
            case (access_way)

                2'b00: begin
                    next_state[2] = 1'b1;
                    next_state[1] = 1'b1;
                end

                2'b01: begin
                    next_state[2] = 1'b1;
                    next_state[1] = 1'b0;
                end

                2'b10: begin
                    next_state[2] = 1'b0;
                    next_state[0] = 1'b1;
                end

                2'b11: begin
                    next_state[2] = 1'b0;
                    next_state[0] = 1'b0;
                end

            endcase
        end
    end

    // Sequential state register
    always @(posedge clk or posedge rst) begin
        if (rst)
            tree_state <= 3'b000;
        else
            tree_state <= next_state;
    end

    // Victim selection
    always @(*) begin
        if (tree_state[2] == 1'b0)
            victim_way = {1'b0, tree_state[1]};
        else
            victim_way = {1'b1, tree_state[0]};
    end

    assign victim_valid = replace_valid;

endmodule
