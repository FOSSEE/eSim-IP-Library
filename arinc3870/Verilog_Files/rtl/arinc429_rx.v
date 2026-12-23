`timescale 1ns/1ps

// =============================================================================
// Module: arinc429_rx
// Description: Synthesizable ARINC 429 Receiver IP with BPRZ Line Decoding,
//              Word Reconstruction, Odd Parity Verification, Frame/Line Error
//              Detection, and Configurable Bit Rates (100k / 12.5k).
//
// Word Structure (32 bits):
//   - Bits [7:0]   : Label (received MSB first: label[7] down to label[0])
//   - Bits [9:8]   : SDI (received LSB first: sdi[0], sdi[1])
//   - Bits [28:10] : Data (received LSB first: data[0] up to data[18])
//   - Bits [30:29] : SSM (received LSB first: ssm[0], ssm[1])
//   - Bit  [31]    : Odd Parity bit (~^word[30:0])
//
// Line Inputs:
//   - rx_pos: recovered positive pulse state
//   - rx_neg: recovered negative pulse state
//   - Simultaneous rx_pos & rx_neg is an illegal line state -> flags frame_error.
// =============================================================================

module arinc429_rx #(
    parameter CLK_FREQ_HZ=1_000_000 // 1 MHz reference clock default
)(
    input wire clk,
    input wire rst_n,
    input wire rate_sel, // 0: 100 kbps (10 us/bit), 1: 12.5 kbps (80 us/bit)
    input wire rx_pos, // Positive pulse line input
    input wire rx_neg, // Negative pulse line input
    output reg [7:0] rx_label, // Recovered label [7:0]
    output reg [1:0] rx_sdi, // Recovered SDI [1:0]
    output reg [18:0] rx_data, // Recovered data [18:0]
    output reg [1:0] rx_ssm, // Recovered SSM [1:0]
    output reg [31:0] rx_word, // Reconstructed 32-bit logical ARINC word
    output reg rx_valid, // 1-cycle strobe for valid 32-bit word received
    output reg parity_error, // Parity check failed flag
    output reg frame_error // Line conflict or framing error flag
);

    // -------------------------------------------------------------------------
    // Bit Timing Constants
    // -------------------------------------------------------------------------
    localparam CYCLES_HIGH_SPEED=CLK_FREQ_HZ/100_000; // 10
    localparam CYCLES_LOW_SPEED=CLK_FREQ_HZ/12_500; // 80
    localparam HALF_CYCLES_HS=CYCLES_HIGH_SPEED/2; // 5
    localparam HALF_CYCLES_LS=CYCLES_LOW_SPEED/2; // 40
    localparam GAP_BITS=4; // Minimum gap in bit periods

    wire [15:0] bit_cycles_total=rate_sel?CYCLES_LOW_SPEED[15:0]:CYCLES_HIGH_SPEED[15:0];
    wire [15:0] bit_cycles_half=rate_sel?HALF_CYCLES_LS[15:0]:HALF_CYCLES_HS[15:0];
    wire [15:0] gap_cycles_min=bit_cycles_total*GAP_BITS;
    wire [15:0] bit_timeout_max=bit_cycles_total*2; // Bit pulse timeout

    // Synchronizers / Edge Detectors for analog comparator inputs
    reg rx_pos_d1, rx_pos_d2;
    reg rx_neg_d1, rx_neg_d2;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_pos_d1<=1'b0;
            rx_pos_d2<=1'b0;
            rx_neg_d1<=1'b0;
            rx_neg_d2<=1'b0;
        end else begin
            rx_pos_d1<=rx_pos;
            rx_pos_d2<=rx_pos_d1;
            rx_neg_d1<=rx_neg;
            rx_neg_d2<=rx_neg_d1;
        end
    end

    wire line_pos=rx_pos_d2;
    wire line_neg=rx_neg_d2;
    wire line_null=(!line_pos&&!line_neg);
    wire line_conflict=(line_pos&&line_neg); // Illegal differential state

    // -------------------------------------------------------------------------
    // Receiver State Machine
    // -------------------------------------------------------------------------
    localparam ST_WAIT_START=3'd0; // Waiting for start of word
    localparam ST_PULSE=3'd1; // Sampling active pulse
    localparam ST_RTZ=3'd2; // Waiting for return-to-zero (Null)
    localparam ST_CHECK_WORD=3'd3; // All 32 bits captured, checking word & parity
    localparam ST_GAP_TRACK=3'd4; // Tracking inter-word gap

    reg [2:0] rx_state;
    reg [5:0] bit_count; // Count 0 to 31
    reg [31:0] raw_bit_stream; // Sequentially captured raw bits [31:0]
    reg [15:0] timer_cnt; // Multi-purpose cycle timer
    reg [15:0] gap_cnt; // Track gap cycles between words
    reg sampled_bit;

    // -------------------------------------------------------------------------
    // Word Reconstruction Logic
    // Maps raw received bit stream back to ARINC 429 logical word fields:
    // Raw bit 0..7   -> label[7] down to label[0]
    // Raw bit 8..9   -> sdi[0], sdi[1]
    // Raw bit 10..28 -> data[0] up to data[18]
    // Raw bit 29..30 -> ssm[0], ssm[1]
    // Raw bit 31     -> parity
    // -------------------------------------------------------------------------
    // Combinational word reconstruction from raw received bit stream:
    // Raw bit 0..7   -> label[7] down to label[0]
    // Raw bit 8..9   -> sdi[0], sdi[1]
    // Raw bit 10..28 -> data[0] up to data[18]
    // Raw bit 29..30 -> ssm[0], ssm[1]
    // Raw bit 31     -> parity
    wire [7:0] rec_label={raw_bit_stream[31], raw_bit_stream[30], raw_bit_stream[29], raw_bit_stream[28],
                             raw_bit_stream[27], raw_bit_stream[26], raw_bit_stream[25], raw_bit_stream[24]};
    wire [1:0] rec_sdi={raw_bit_stream[22], raw_bit_stream[23]};
    wire [18:0] rec_data={raw_bit_stream[3], raw_bit_stream[4], raw_bit_stream[5], raw_bit_stream[6],
                             raw_bit_stream[7], raw_bit_stream[8], raw_bit_stream[9], raw_bit_stream[10],
                             raw_bit_stream[11], raw_bit_stream[12], raw_bit_stream[13], raw_bit_stream[14],
                             raw_bit_stream[15], raw_bit_stream[16], raw_bit_stream[17], raw_bit_stream[18],
                             raw_bit_stream[19], raw_bit_stream[20], raw_bit_stream[21]};
    wire [1:0] rec_ssm={raw_bit_stream[1], raw_bit_stream[2]};
    wire rec_par=raw_bit_stream[0];
    wire [31:0] rec_word={rec_par, rec_ssm, rec_data, rec_sdi, rec_label};

    // -------------------------------------------------------------------------
    // Receiver Sequential Control
    // -------------------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_state<=ST_WAIT_START;
            bit_count<=6'd0;
            raw_bit_stream<=32'd0;
            timer_cnt<=16'd0;
            gap_cnt<=16'hFFFF; // Assume ample gap at reset
            sampled_bit<=1'b0;
            rx_label<=8'd0;
            rx_sdi<=2'd0;
            rx_data<=19'd0;
            rx_ssm<=2'd0;
            rx_word<=32'd0;
            rx_valid<=1'b0;
            parity_error<=1'b0;
            frame_error<=1'b0;
        end else begin
            // Default 1-cycle strobe clears
            rx_valid<=1'b0;

            // Illegal line conflict detection (simultaneous high on pos and neg)
            if (line_conflict) begin
                frame_error<=1'b1;
            end

            case (rx_state)
                ST_WAIT_START: begin
                    timer_cnt<=16'd0;
                    if (gap_cnt<16'hFFFF)
                        gap_cnt<=gap_cnt+1'b1;

                    // Check for start of active bit pulse
                    if (line_pos^line_neg) begin
                        // A new pulse has begun
                        sampled_bit<=line_pos; // 1 if pos active, 0 if neg active
                        bit_count<=6'd0;
                        raw_bit_stream<=32'd0;
                        timer_cnt<=16'd1;
                        rx_state<=ST_PULSE;

                        // Check inter-word gap rule if a previous word was received
                        if (gap_cnt<gap_cycles_min) begin
                            frame_error<=1'b1; // Gap violation!
                        end else begin
                            frame_error<=1'b0;
                        end
                    end
                end

                ST_PULSE: begin
                    // Pulse is active; count cycles to sample midpoint and await RTZ
                    if (line_null) begin
                        // Line returned to zero early or normally
                        raw_bit_stream<={raw_bit_stream[30:0], sampled_bit};
                        timer_cnt<=16'd0;
                        rx_state<=ST_RTZ;
                    end else if (timer_cnt>=bit_timeout_max) begin
                        // Line stuck in active state too long -> framing error
                        frame_error<=1'b1;
                        rx_state<=ST_WAIT_START;
                    end else begin
                        timer_cnt<=timer_cnt+1'b1;
                        // Continue tracking pulse level
                        if (line_pos) sampled_bit<=1'b1;
                        if (line_neg) sampled_bit<=1'b0;
                    end
                end

                ST_RTZ: begin
                    // Return-to-zero interval between bit pulses
                    if (line_pos^line_neg) begin
                        // Next bit pulse started!
                        sampled_bit<=line_pos;
                        timer_cnt<=16'd1;
                        if (bit_count==6'd31) begin
                            // Unexpected pulse before word completion processing
                            frame_error<=1'b1;
                            bit_count<=6'd0;
                            rx_state<=ST_PULSE;
                        end else begin
                            bit_count<=bit_count+1'b1;
                            rx_state<=ST_PULSE;
                        end
                    end else if (bit_count==6'd31&&timer_cnt>=(bit_cycles_total-bit_cycles_half)) begin
                        // All 32 bits and bit 31 RTZ have completed!
                        rx_state<=ST_CHECK_WORD;
                    end else if (timer_cnt>=(bit_cycles_total*4)) begin
                        // Line remained idle before 32 bits received -> incomplete frame timeout
                        frame_error<=1'b1;
                        rx_state<=ST_WAIT_START;
                    end else begin
                        timer_cnt<=timer_cnt+1'b1;
                    end
                end

                ST_CHECK_WORD: begin
                    // Decode word fields from raw_bit_stream
                    rx_word<=rec_word;
                    rx_label<=rec_label;
                    rx_sdi<=rec_sdi;
                    rx_data<=rec_data;
                    rx_ssm<=rec_ssm;

                    // Odd parity check: total XOR of all 32 bits must equal 1
                    if (^rec_word) begin
                        // Parity is correct (odd)
                        parity_error<=1'b0;
                        if (!frame_error) begin
                            rx_valid<=1'b1;
                        end
                    end else begin
                        // Parity error detected!
                        parity_error<=1'b1;
                        rx_valid<=1'b0;
                    end

                    gap_cnt<=16'd0; // Begin measuring inter-word gap
                    rx_state<=ST_GAP_TRACK;
                end

                ST_GAP_TRACK: begin
                    if (gap_cnt<16'hFFFF)
                        gap_cnt<=gap_cnt+1'b1;

                    // If line becomes active, evaluate whether gap was respected
                    if (line_pos^line_neg) begin
                        sampled_bit<=line_pos;
                        bit_count<=6'd0;
                        raw_bit_stream<=32'd0;
                        timer_cnt<=16'd1;
                        rx_state<=ST_PULSE;

                        if (gap_cnt<gap_cycles_min) begin
                            frame_error<=1'b1;
                        end else begin
                            frame_error<=1'b0;
                        end
                    end else if (gap_cnt>=gap_cycles_min) begin
                        // Normal gap achieved, transition back to wait
                        rx_state<=ST_WAIT_START;
                    end
                end

                default: rx_state<=ST_WAIT_START;
            endcase
        end
    end

endmodule
