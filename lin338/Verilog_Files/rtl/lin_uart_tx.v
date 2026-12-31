`timescale 1ns / 1ps

module lin_uart_tx #(
    parameter CLKS_PER_BIT=16
) (
    input wire clk,
    input wire reset,
    input wire start,
    input wire [7:0] data,
    output reg tx,
    output reg busy,
    output reg done
);

    localparam IDLE=2'b00;
    localparam START=2'b01;
    localparam DATA=2'b10;
    localparam STOP=2'b11;

    reg [1:0] state;
    reg [15:0] clk_count;
    reg [2:0] bit_index;
    reg [7:0] tx_data;

    always @(posedge clk) begin
        if (reset) begin
            state<=IDLE;
            tx<=1'b1; // Bus idle is high (recessive)
            busy<=1'b0;
            done<=1'b0;
            clk_count<=0;
            bit_index<=0;
            tx_data<=0;
        end else begin
            done<=1'b0; // Default clear

            case (state)
                IDLE: begin
                    tx<=1'b1;
                    busy<=1'b0;
                    clk_count<=0;
                    bit_index<=0;
                    if (start) begin
                        busy<=1'b1;
                        tx_data<=data;
                        state<=START;
                        tx<=1'b0; // Start bit
                    end
                end

                START: begin
                    if (clk_count<CLKS_PER_BIT-1) begin
                        clk_count<=clk_count+1;
                    end else begin
                        clk_count<=0;
                        state<=DATA;
                        tx<=tx_data[0];
                    end
                end

                DATA: begin
                    if (clk_count<CLKS_PER_BIT-1) begin
                        clk_count<=clk_count+1;
                    end else begin
                        clk_count<=0;
                        if (bit_index<7) begin
                            bit_index<=bit_index+1;
                            tx<=tx_data[bit_index+1];
                        end else begin
                            bit_index<=0;
                            state<=STOP;
                            tx<=1'b1; // Stop bit
                        end
                    end
                end

                STOP: begin
                    if (clk_count<CLKS_PER_BIT-1) begin
                        clk_count<=clk_count+1;
                    end else begin
                        state<=IDLE;
                        busy<=1'b0;
                        done<=1'b1;
                    end
                end

                default :state<=IDLE;
            endcase
        end
    end

endmodule
