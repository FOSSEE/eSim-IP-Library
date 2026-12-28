// --- cfar_ca_detector.v ---
`timescale 1ns/1ps

module cfar_ca_detector (
    input wire clk,
    input wire rst,
    input wire enable,

    input wire [7:0] cut,

    input wire [7:0] train0,
    input wire [7:0] train1,
    input wire [7:0] train2,
    input wire [7:0] train3,
    input wire [7:0] train4,
    input wire [7:0] train5,
    input wire [7:0] train6,
    input wire [7:0] train7,

    output reg detection,
    output reg valid,
    output reg [10:0] noise_sum,
    output reg [11:0] threshold
);

    wire [10:0] training_sum;

    assign training_sum =
        train0 + train1 +
        train2 + train3 +
        train4 + train5 +
        train6 + train7;

    wire [11:0] calculated_threshold;

    assign calculated_threshold = {1'b0, training_sum} << 1;

    wire [10:0] cut_scaled;

    assign cut_scaled = {3'b000, cut} << 3;

    always @(posedge clk or posedge rst) begin

        if (rst) begin
            detection <= 1'b0;
            valid <= 1'b0;
            noise_sum <= 11'd0;
            threshold <= 12'd0;
        end

        else begin

            valid <= 1'b0;

            if (enable) begin

                noise_sum <= training_sum;
                threshold <= calculated_threshold;

                if (cut_scaled > calculated_threshold)
                    detection <= 1'b1;
                else
                    detection <= 1'b0;

                valid <= 1'b1;

            end
        end
    end

endmodule
