`timescale 1ns / 1ps

module pulse_width_measure (
    input wire clk,
    input wire rst,
    input wire pulse_in,
    output reg [7:0] width_out
);

    reg [7:0] counter;
    reg pulse_in_d;

    always @(posedge clk or posedge rst) begin

        if (rst) begin
            counter   <= 8'd0;
            width_out <= 8'd0;
            pulse_in_d <= 1'b0;
        end

        else begin

            pulse_in_d <= pulse_in;

            // Rising edge: Start measurement
            if (pulse_in && !pulse_in_d) begin
                counter <= 8'd1;
            end

            // Pulse remains HIGH: Increment counter
            else if (pulse_in && pulse_in_d) begin
                if (counter < 8'd255)
                    counter <= counter + 1'b1;
            end

            // Falling edge: Store measurement
            else if (!pulse_in && pulse_in_d) begin
                width_out <= counter;
                counter <= 8'd0;
            end

        end
    end

endmodule