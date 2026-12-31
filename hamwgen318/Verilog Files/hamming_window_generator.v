`timescale 1ns / 1ps

module hamming_window_generator (
    input wire clk,
    input wire rst,
    input wire start,
    output reg [15:0] coeff_out,
    output reg valid,
    output reg done
);

    reg [2:0] count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count     <= 3'd0;
            coeff_out <= 16'd0;
            valid     <= 1'b0;
            done      <= 1'b0;
        end
        else begin
            // Default valid to 0 unless actively outputting
            valid <= 1'b0;
            
            // Clear 'done' if start is lowered, arming it for the next trigger
            if (!start) begin
                done <= 1'b0;
            end

            if (start && !done) begin
                case (count)
                    3'd0: coeff_out <= 16'd5243;
                    3'd1: coeff_out <= 16'd11555;
                    3'd2: coeff_out <= 16'd24641;
                    3'd3: coeff_out <= 16'd32442;
                    3'd4: coeff_out <= 16'd32442;
                    3'd5: coeff_out <= 16'd24641;
                    3'd6: coeff_out <= 16'd11555;
                    3'd7: coeff_out <= 16'd5243;
                endcase

                valid <= 1'b1;

                if (count == 3'd7) begin
                    done  <= 1'b1;
                    count <= 3'd0; // Reset counter for the next window frame
                end
                else begin
                    count <= count + 1'b1;
                end
            end
        end
    end

endmodule