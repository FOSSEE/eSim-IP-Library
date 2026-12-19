
`timescale 1ns / 1ps

module hardware_token_bucket (
    input wire clk,
    input wire rst,

    input wire packet_req,
    input wire [7:0] packet_cost,

    input wire [7:0] bucket_capacity,
    input wire [7:0] refill_interval,

    output reg packet_accept,
    output reg packet_reject,

    output reg [7:0] token_count,

    output wire bucket_full,
    output wire bucket_empty
);

    reg [7:0] refill_counter;

    // Bucket status indicators
    assign bucket_full = (token_count >= bucket_capacity);
    assign bucket_empty = (token_count == 8'd0);

    always @(posedge clk or posedge rst) begin

        if (rst) begin
            token_count   <= bucket_capacity;
            refill_counter <= 8'd0;

            packet_accept <= 1'b0;
            packet_reject <= 1'b0;
        end

        else begin

            // Default output pulses
            packet_accept <= 1'b0;
            packet_reject <= 1'b0;

            // Refill timer
            if (refill_interval != 8'd0) begin

                if (refill_counter >= refill_interval - 1'b1) begin
                    refill_counter <= 8'd0;

                    // Add one token if bucket is not full
                    if (token_count < bucket_capacity)
                        token_count <= token_count + 1'b1;
                end

                else begin
                    refill_counter <= refill_counter + 1'b1;
                end
            end

            // Packet request handling
            if (packet_req) begin

                if (token_count >= packet_cost) begin

                    token_count <= token_count - packet_cost;
                    packet_accept <= 1'b1;

                end

                else begin

                    packet_reject <= 1'b1;

                end
            end

        end
    end

endmodule
