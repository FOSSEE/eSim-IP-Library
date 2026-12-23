`timescale 1ns/1ps

module dmx512_rx #(
    parameter integer CLK_HZ=50_000_000,
    parameter integer BAUD_RATE=250_000,
    parameter integer NUM_CHANNELS=8,
    parameter integer RX_MIN_BREAK_US=88,
    parameter integer RX_MIN_MAB_US=8
)(
    input wire clk,
    input wire reset,
    input wire rx_serial,
    output reg [7:0] rx_data,
    output reg [7:0] rx_channel_index,
    output reg rx_data_valid,
    output reg rx_frame_valid,
    output reg rx_break_detected,
    output reg rx_error
);

    localparam integer BIT_CYCLES=CLK_HZ/BAUD_RATE;
    localparam integer HALF_BIT_CYCLES=(CLK_HZ/BAUD_RATE)/2;
    localparam integer RX_BREAK_CYCLES=(CLK_HZ/1_000_000)*RX_MIN_BREAK_US;
    localparam integer RX_MAB_CYCLES=(CLK_HZ/1_000_000)*RX_MIN_MAB_US;
    localparam integer MAB_CYCLES_ADJ=RX_MAB_CYCLES-1;

    localparam [2:0]
        RX_IDLE_WAIT_BREAK=3'd0,
        RX_IN_BREAK=3'd1,
        RX_MAB=3'd2,
        RX_WAIT_START_BIT=3'd3,
        RX_SAMPLE_START=3'd4,
        RX_SAMPLE_DATA=3'd5,
        RX_SAMPLE_STOP1=3'd6,
        RX_SAMPLE_STOP2=3'd7;

    reg [2:0] state;
    reg rx_sync_stage1;
    reg rx_sync;
    reg rx_sync_d;

    reg [31:0] low_cnt;
    reg [31:0] mab_cnt;
    reg [31:0] sample_cnt;
    reg [2:0] bit_idx;
    reg [7:0] shift_reg;
    reg [31:0] slot_counter;
    reg is_start_code;
    reg mab_ok;

    wire rx_falling_edge=(rx_sync_d&&!rx_sync);

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            rx_sync_stage1<=1'b1;
            rx_sync<=1'b1;
            rx_sync_d<=1'b1;
        end else begin
            rx_sync_stage1<=rx_serial;
            rx_sync<=rx_sync_stage1;
            rx_sync_d<=rx_sync;
        end
    end

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            low_cnt<=32'd0;
        end else begin
            if (!rx_sync) begin
                if (low_cnt<RX_BREAK_CYCLES) begin
                    low_cnt<=low_cnt+32'd1;
                end
            end else begin
                low_cnt<=32'd0;
            end
        end
    end

    wire break_detected_condition=(low_cnt>=RX_BREAK_CYCLES);

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state<=RX_IDLE_WAIT_BREAK;
            rx_data<=8'h00;
            rx_channel_index<=8'd0;
            rx_data_valid<=1'b0;
            rx_frame_valid<=1'b0;
            rx_break_detected<=1'b0;
            rx_error<=1'b0;
            mab_cnt<=32'd0;
            sample_cnt<=32'd0;
            bit_idx<=3'd0;
            shift_reg<=8'h00;
            slot_counter<=32'd0;
            is_start_code<=1'b1;
            mab_ok<=1'b0;
        end else begin

            rx_data_valid<=1'b0;
            rx_frame_valid<=1'b0;

            if (break_detected_condition) begin
                rx_break_detected<=1'b1;
                rx_error<=1'b0;
                is_start_code<=1'b1;
                slot_counter<=32'd0;
                mab_cnt<=32'd0;
                mab_ok<=1'b0;
                sample_cnt<=32'd0;
                state<=RX_IN_BREAK;
            end else begin
                case (state)
                    RX_IDLE_WAIT_BREAK: begin

                        rx_break_detected<=1'b0;
                    end

                    RX_IN_BREAK: begin

                        rx_break_detected<=1'b1;
                        if (rx_sync) begin
                            mab_cnt<=32'd0;
                            mab_ok<=1'b0;
                            state<=RX_MAB;
                        end
                    end

                    RX_MAB: begin

                        if (rx_sync) begin
                            if (mab_cnt<MAB_CYCLES_ADJ) begin
                                mab_cnt<=mab_cnt+32'd1;
                            end else begin
                                mab_ok<=1'b1;
                            end
                        end else begin

                            if (!mab_ok) begin

                                rx_error<=1'b1;
                                rx_break_detected<=1'b0;
                                state<=RX_IDLE_WAIT_BREAK;
                            end else begin

                                rx_break_detected<=1'b0;
                                sample_cnt<=32'd0;
                                is_start_code<=1'b1;
                                state<=RX_SAMPLE_START;
                            end
                        end
                    end

                    RX_WAIT_START_BIT: begin

                        if (rx_falling_edge) begin
                            sample_cnt<=32'd0;
                            state<=RX_SAMPLE_START;
                        end
                    end

                    RX_SAMPLE_START: begin

                        if (sample_cnt<HALF_BIT_CYCLES-1) begin
                            sample_cnt<=sample_cnt+32'd1;
                        end else begin
                            sample_cnt<=32'd0;
                            if (rx_sync!=1'b0) begin

                                rx_error<=1'b1;
                                state<=RX_IDLE_WAIT_BREAK;
                            end else begin

                                bit_idx<=3'd0;
                                state<=RX_SAMPLE_DATA;
                            end
                        end
                    end

                    RX_SAMPLE_DATA: begin

                        if (sample_cnt<BIT_CYCLES-1) begin
                            sample_cnt<=sample_cnt+32'd1;
                        end else begin
                            sample_cnt<=32'd0;
                            shift_reg[bit_idx]<=rx_sync;
                            if (bit_idx<3'd7) begin
                                bit_idx<=bit_idx+3'd1;
                            end else begin
                                bit_idx<=3'd0;
                                state<=RX_SAMPLE_STOP1;
                            end
                        end
                    end

                    RX_SAMPLE_STOP1: begin

                        if (sample_cnt<BIT_CYCLES-1) begin
                            sample_cnt<=sample_cnt+32'd1;
                        end else begin
                            sample_cnt<=32'd0;
                            if (rx_sync!=1'b1) begin

                                rx_error<=1'b1;
                                state<=RX_IDLE_WAIT_BREAK;
                            end else begin
                                state<=RX_SAMPLE_STOP2;
                            end
                        end
                    end

                    RX_SAMPLE_STOP2: begin

                        if (sample_cnt<BIT_CYCLES-1) begin
                            sample_cnt<=sample_cnt+32'd1;
                        end else begin
                            sample_cnt<=32'd0;
                            if (rx_sync!=1'b1) begin

                                rx_error<=1'b1;
                                state<=RX_IDLE_WAIT_BREAK;
                            end else begin

                                if (is_start_code) begin
                                    if (shift_reg==8'h00) begin

                                        is_start_code<=1'b0;
                                        slot_counter<=32'd1;
                                        state<=RX_WAIT_START_BIT;
                                    end else begin

                                        rx_error<=1'b1;
                                        state<=RX_IDLE_WAIT_BREAK;
                                    end
                                end else begin

                                    rx_data<=shift_reg;
                                    rx_channel_index<=slot_counter[7:0];
                                    rx_data_valid<=1'b1;
                                    if (slot_counter==NUM_CHANNELS) begin
                                        rx_frame_valid<=1'b1;
                                    end
                                    slot_counter<=slot_counter+32'd1;
                                    state<=RX_WAIT_START_BIT;
                                end
                            end
                        end
                    end

                    default: begin
                        state<=RX_IDLE_WAIT_BREAK;
                    end
                endcase
            end
        end
    end

endmodule
