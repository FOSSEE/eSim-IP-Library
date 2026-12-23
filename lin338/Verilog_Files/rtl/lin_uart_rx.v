`timescale 1ns / 1ps

module lin_uart_rx #(
    parameter CLKS_PER_BIT=16
) (
    input wire clk,
    input wire reset,
    input wire rx,
    output reg [7:0] data,
    output reg valid
);

    localparam IDLE=2'b00;
    localparam START=2'b01;
    localparam DATA=2'b10;
    localparam STOP=2'b11;

    reg [1:0] state;
    reg [15:0] clk_count;
    reg [2:0] bit_index;
    reg [7:0] rx_data;

    always @(posedge clk) begin
        if (reset) begin
            state<=IDLE;
            data<=8'h00;
            valid<=1'b0;
            clk_count<=0;
            bit_index<=0;
            rx_data<=0;
        end else begin
            valid<=1'b0; // Default clear

            case (state)
                IDLE: begin
                    clk_count<=0;
                    bit_index<=0;
                    if (rx==1'b0) begin // Start bit detected
                        state<=START;
                    end
                end

                START: begin
                    // Sample in the middle of the start bit, then move to DATA
                    if (clk_count==(CLKS_PER_BIT/2)-1) begin
                        if (rx==1'b0) begin
                            clk_count<=0;
                            state<=DATA;
                        end else begin
                            state<=IDLE; // False start
                        end
                    end else begin
                        clk_count<=clk_count+1;
                    end
                end

                DATA: begin
                    if (clk_count<CLKS_PER_BIT-1) begin
                        clk_count<=clk_count+1;
                    end else begin
                        clk_count<=0;
                        rx_data[bit_index]<=rx; // Sample at end of clks_per_bit (middle of bit technically based on start sync)
                        if (bit_index<7) begin
                            bit_index<=bit_index+1;
                        end else begin
                            bit_index<=0;
                            state<=STOP;
                        end
                    end
                end

                STOP: begin
                    // Wait for the middle of the stop bit (which is one full bit time from the D7 sample)
                    if (clk_count<CLKS_PER_BIT-1) begin
                        clk_count<=clk_count+1;
                    end else begin
                        state<=IDLE;
                        if (rx==1'b1) begin // Valid stop bit
                            data<=rx_data;
                            valid<=1'b1;
                        end
                    end
                end

                default :state<=IDLE;
            endcase
        end
    end

endmodule
