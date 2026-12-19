`timescale 1ns/1ps

module dmx512_tx #(
    parameter integer CLK_HZ=50_000_000,
    parameter integer BAUD_RATE=250_000,
    parameter integer BREAK_US=100,
    parameter integer MAB_US=12,
    parameter integer NUM_CHANNELS=8
)(
    input wire clk,
    input wire reset,
    input wire tx_start,
    input wire wr_en,
    input wire [2:0] data_addr,
    input wire [7:0] data_in,
    output reg tx_serial,
    output reg tx_busy,
    output reg tx_done
);

    localparam integer BIT_CYCLES=CLK_HZ/BAUD_RATE;
    localparam integer BREAK_CYCLES=(CLK_HZ/1_000_000)*BREAK_US;
    localparam integer MAB_CYCLES=(CLK_HZ/1_000_000)*MAB_US;

    localparam [1:0]
        ST_IDLE=2'd0,
        ST_BREAK=2'd1,
        ST_MAB=2'd2,
        ST_SEND=2'd3;

    reg [1:0] state;
    reg [31:0] cycle_cnt;
    reg [31:0] ch_idx;
    reg [3:0] bit_idx;
    reg [10:0] tx_frame;
    reg [7:0] ch_ram [0:NUM_CHANNELS-1];
    integer i;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state<=ST_IDLE;
            cycle_cnt<=32'd0;
            ch_idx<=32'd0;
            bit_idx<=4'd0;
            tx_frame<=11'b11111111111;
            tx_serial<=1'b1;
            tx_busy<=1'b0;
            tx_done<=1'b0;
            ch_ram[0]<=8'hA5;
            ch_ram[1]<=8'hFF;
            ch_ram[2]<=8'h55;
            ch_ram[3]<=8'hAA;
            ch_ram[4]<=8'h01;
            ch_ram[5]<=8'h80;
            ch_ram[6]<=8'h7E;
            ch_ram[7]<=8'hC3;
        end else begin
            tx_done<=1'b0;

            if (wr_en && (state==ST_IDLE)) begin
                if ({29'd0, data_addr} < NUM_CHANNELS) begin
                    ch_ram[data_addr]<=data_in;
                end
            end

            case (state)
                ST_IDLE: begin
                    tx_serial<=1'b1;
                    tx_busy<=1'b0;
                    cycle_cnt<=32'd0;
                    ch_idx<=32'd0;
                    bit_idx<=4'd0;
                    if (tx_start) begin
                        state<=ST_BREAK;
                        tx_busy<=1'b1;
                        tx_serial<=1'b0;
                    end
                end

                ST_BREAK: begin
                    tx_serial<=1'b0;
                    tx_busy<=1'b1;
                    if (cycle_cnt>=BREAK_CYCLES-1) begin
                        cycle_cnt<=32'd0;
                        state<=ST_MAB;
                        tx_serial<=1'b1;
                    end else begin
                        cycle_cnt<=cycle_cnt+1;
                    end
                end

                ST_MAB: begin
                    tx_serial<=1'b1;
                    tx_busy<=1'b1;
                    if (cycle_cnt>=MAB_CYCLES-1) begin
                        cycle_cnt<=32'd0;
                        state<=ST_SEND;
                        ch_idx<=32'd0;
                        bit_idx<=4'd0;
                        tx_frame<={2'b11, 8'h00, 1'b0};
                        tx_serial<=1'b0;
                    end else begin
                        cycle_cnt<=cycle_cnt+1;
                    end
                end

                ST_SEND: begin
                    tx_busy<=1'b1;
                    tx_serial<=tx_frame[0];
                    if (cycle_cnt>=BIT_CYCLES-1) begin
                        cycle_cnt<=32'd0;
                        if (bit_idx>=4'd10) begin
                            bit_idx<=4'd0;
                            if (ch_idx>=NUM_CHANNELS) begin
                                state<=ST_IDLE;
                                tx_busy<=1'b0;
                                tx_done<=1'b1;
                                tx_serial<=1'b1;
                            end else begin
                                ch_idx<=ch_idx+1;
                                tx_frame<={2'b11, ch_ram[ch_idx], 1'b0};
                            end
                        end else begin
                            bit_idx<=bit_idx+1;
                            tx_frame<={1'b1, tx_frame[10:1]};
                        end
                    end else begin
                        cycle_cnt<=cycle_cnt+1;
                    end
                end

                default: begin
                    state<=ST_IDLE;
                end
            endcase
        end
    end

endmodule
