`timescale 1ns/1ps
module hardware_priority_queue (
    input clk,
    input rst,
    input enqueue,
    input dequeue,
    input [7:0] data_in,
    input [3:0] priority_in,

    output reg [7:0] data_out,
    output reg [3:0] priority_out,
    output full,
    output empty,
    output valid
);

    reg [7:0] data_mem [0:7];
    reg [3:0] priority_mem [0:7];
    reg [2:0] age_mem [0:7];
    reg [7:0] valid_mem;

    integer i;
    integer count;
    integer free_index;
    integer winner_index;

    reg free_found;
    reg do_push;
    reg do_pop;

    // Count valid entries
    always @(*) begin
        count = 0;
        for (i = 0; i < 8; i = i + 1)
            if (valid_mem[i])
                count = count + 1;
    end

    assign full  = (count == 8);
    assign empty = (count == 0);
    assign valid = !empty;

    // Find the highest-priority entry.
    // For equal priorities, smaller age means older entry.
    always @(*) begin
        winner_index = -1;

        for (i = 0; i < 8; i = i + 1) begin
            if (valid_mem[i]) begin
                if (winner_index == -1)
                    winner_index = i;
                else if (priority_mem[i] >
                         priority_mem[winner_index])
                    winner_index = i;
                else if ((priority_mem[i] ==
                          priority_mem[winner_index]) &&
                         (age_mem[i] <
                          age_mem[winner_index]))
                    winner_index = i;
            end
        end
    end

    // Output highest-priority entry
    always @(*) begin
        data_out = 8'b0;
        priority_out = 4'b0;

        if (winner_index != -1) begin
            data_out = data_mem[winner_index];
            priority_out = priority_mem[winner_index];
        end
    end

    // Find an available storage location
    always @(*) begin
        free_found = 0;
        free_index = 0;

        for (i = 0; i < 8; i = i + 1) begin
            if (!valid_mem[i] && !free_found) begin
                free_found = 1;
                free_index = i;
            end
        end
    end

    // Queue operation control
    always @(*) begin
        do_pop = dequeue && !empty;

        do_push = enqueue &&
                  (free_found || do_pop);
    end

    // Sequential queue operation
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            valid_mem <= 8'b0;

            for (i = 0; i < 8; i = i + 1) begin
                data_mem[i] <= 8'b0;
                priority_mem[i] <= 4'b0;
                age_mem[i] <= 3'b0;
            end
        end
        else begin

            // Remove highest-priority entry
            if (do_pop) begin
                valid_mem[winner_index] <= 1'b0;

                for (i = 0; i < 8; i = i + 1) begin
                    if (valid_mem[i] &&
                        (age_mem[i] > age_mem[winner_index]))
                        age_mem[i] <= age_mem[i] - 1'b1;
                end
            end

            // Insert new entry
            if (do_push) begin

                if (free_found)
                    free_index = free_index;
                else
                    free_index = winner_index;

                data_mem[free_index] <= data_in;
                priority_mem[free_index] <= priority_in;

                if (do_pop)
                    age_mem[free_index] <= count - 1;
                else
                    age_mem[free_index] <= count;

                valid_mem[free_index] <= 1'b1;
            end
        end
    end

endmodule
