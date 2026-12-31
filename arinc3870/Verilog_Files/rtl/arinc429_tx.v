`timescale 1ns/1ps

// =============================================================================
// Module: arinc429_tx
// Description: Synthesizable ARINC 429 Transmitter IP with BPRZ Encoding,
//              Odd Parity Generation, Configurable Bit Rates (100k / 12.5k),
//              and Standard Inter-Word Gap Enforcement.
//
// Word Structure (32 bits):
//   - Bits [7:0]   : Label (transmitted MSB first: label[7] down to label[0])
//   - Bits [9:8]   : SDI (transmitted LSB first: sdi[0], sdi[1])
//   - Bits [28:10] : Data (transmitted LSB first: data[0] to data[18])
//   - Bits [30:29] : SSM (transmitted LSB first: ssm[0], ssm[1])
//   - Bit  [31]    : Odd Parity bit (~^word[30:0])
//
// Signaling:
//   - Bipolar Return-to-Zero (BPRZ) logical pulse controls:
//     * Logical '1' : tx_pos = 1, tx_neg = 0 for first half bit period,
//                     then tx_pos = 0, tx_neg = 0 (Null) for second half.
//     * Logical '0' : tx_pos = 0, tx_neg = 1 for first half bit period,
//                     then tx_pos = 0, tx_neg = 0 (Null) for second half.
//   - Minimum 4 bit periods inter-word gap in Null state.
// =============================================================================

module arinc429_tx #(
    parameter CLK_FREQ_HZ=1_000_000 // 1 MHz reference clock default
)(
    input wire clk,
    input wire rst_n,
    input wire rate_sel, // 0: 100 kbps (10 us/bit), 1: 12.5 kbps (80 us/bit)
    input wire tx_start, // Pulse to start transmission
    input wire [7:0] tx_label, // Logical label [7:0]
    input wire [1:0] tx_sdi, // Source/Destination Identifier [1:0]
    input wire [18:0] tx_data, // Data payload [18:0]
    input wire [1:0] tx_ssm, // Sign/Status Matrix [1:0]
    output reg tx_pos, // Positive pulse line control
    output reg tx_neg, // Negative pulse line control
    output reg tx_busy, // Transmitter busy flag
    output reg tx_done // Word transmitted + gap complete strobe
);

    // -------------------------------------------------------------------------
    // Bit Timing Constants
    // At 1 MHz clk:
    //   100 kbps  -> 10 us  = 10 clk cycles (pulse: 5 cycles, null: 5 cycles)
    //   12.5 kbps -> 80 us  = 80 clk cycles (pulse: 40 cycles, null: 40 cycles)
    // -------------------------------------------------------------------------
    localparam CYCLES_HIGH_SPEED=CLK_FREQ_HZ/100_000; // 10
    localparam CYCLES_LOW_SPEED=CLK_FREQ_HZ/12_500; // 80
    localparam HALF_CYCLES_HS=CYCLES_HIGH_SPEED/2; // 5
    localparam HALF_CYCLES_LS=CYCLES_LOW_SPEED/2; // 40
    localparam GAP_BITS=4; // Minimum inter-word gap in bit times

    // Timing divider limits
    wire [15:0] bit_cycles_total=rate_sel?CYCLES_LOW_SPEED[15:0]:CYCLES_HIGH_SPEED[15:0];
    wire [15:0] bit_cycles_half=rate_sel?HALF_CYCLES_LS[15:0]:HALF_CYCLES_HS[15:0];
    wire [15:0] gap_cycles_total=bit_cycles_total*GAP_BITS;

    // -------------------------------------------------------------------------
    // Internal Registers
    // -------------------------------------------------------------------------
    reg [31:0] tx_shift_reg; // 32-bit serialization buffer
    reg [5:0] bit_index; // Current bit index (0 to 31)
    reg [15:0] clk_div_cnt; // Clock cycle counter for bit/gap timing
    reg [1:0] state;

    localparam ST_IDLE=2'd0;
    localparam ST_PULSE=2'd1; // First half of bit period (pulse active)
    localparam ST_RTZ=2'd2; // Second half of bit period (return to zero)
    localparam ST_GAP=2'd3; // Inter-word null gap (>= 4 bit periods)

    // Current bit being transmitted
    wire current_bit=tx_shift_reg[31];

    // Combinational word assembly and serialization mapping:
    // Order:
    //   Bit  0..7  : label[7] down to label[0]
    //   Bit  8..9  : sdi[0], sdi[1]
    //   Bit 10..28 : data[0] up to data[18]
    //   Bit 29..30 : ssm[0], ssm[1]
    //   Bit 31     : odd parity bit (~^word[30:0])
    wire [31:0] logical_word_raw={1'b0, tx_ssm, tx_data, tx_sdi, tx_label};
    wire calc_odd_parity=~^logical_word_raw[30:0];

    wire [31:0] assembled_tx_word={
        tx_label[7], tx_label[6], tx_label[5], tx_label[4],
        tx_label[3], tx_label[2], tx_label[1], tx_label[0],
        tx_sdi[0], tx_sdi[1],
        tx_data[0], tx_data[1], tx_data[2], tx_data[3],
        tx_data[4], tx_data[5], tx_data[6], tx_data[7],
        tx_data[8], tx_data[9], tx_data[10], tx_data[11],
        tx_data[12], tx_data[13], tx_data[14], tx_data[15],
        tx_data[16], tx_data[17], tx_data[18],
        tx_ssm[0], tx_ssm[1],
        calc_odd_parity
    };

    // -------------------------------------------------------------------------
    // FSM and Transmission Timing
    // -------------------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state<=ST_IDLE;
            tx_shift_reg<=32'd0;
            bit_index<=6'd0;
            clk_div_cnt<=16'd0;
            tx_pos<=1'b0;
            tx_neg<=1'b0;
            tx_busy<=1'b0;
            tx_done<=1'b0;
        end else begin
            tx_done<=1'b0; // Default pulse

            case (state)
                ST_IDLE: begin
                    tx_pos<=1'b0;
                    tx_neg<=1'b0;
                    clk_div_cnt<=16'd0;
                    bit_index<=6'd0;
                    if (tx_start) begin
                        tx_shift_reg<=assembled_tx_word;
                        tx_busy<=1'b1;
                        state<=ST_PULSE;
                        // Set initial pulse output immediately
                        if (tx_label[7]) begin
                            tx_pos<=1'b1;
                            tx_neg<=1'b0;
                        end else begin
                            tx_pos<=1'b0;
                            tx_neg<=1'b1;
                        end
                    end else begin
                        tx_busy<=1'b0;
                    end
                end

                ST_PULSE: begin
                    // Active half of bit period
                    if (clk_div_cnt+1'b1>=bit_cycles_half) begin
                        // Transition to Return-to-Zero (Null)
                        clk_div_cnt<=16'd0;
                        tx_pos<=1'b0;
                        tx_neg<=1'b0;
                        state<=ST_RTZ;
                    end else begin
                        clk_div_cnt<=clk_div_cnt+1'b1;
                        // Hold active pulse
                        if (current_bit) begin
                            tx_pos<=1'b1;
                            tx_neg<=1'b0;
                        end else begin
                            tx_pos<=1'b0;
                            tx_neg<=1'b1;
                        end
                    end
                end

                ST_RTZ: begin
                    // Return-to-zero half of bit period
                    tx_pos<=1'b0;
                    tx_neg<=1'b0;
                    if (clk_div_cnt+1'b1>=(bit_cycles_total-bit_cycles_half)) begin
                        clk_div_cnt<=16'd0;
                        if (bit_index==6'd31) begin
                            // Word complete -> transition to Inter-word Gap
                            bit_index<=6'd0;
                            state<=ST_GAP;
                        end else begin
                            // Shift to next bit
                            tx_shift_reg<={tx_shift_reg[30:0], 1'b0};
                            bit_index<=bit_index+1'b1;
                            state<=ST_PULSE;
                            // Pre-assert next pulse output
                            if (tx_shift_reg[30]) begin
                                tx_pos<=1'b1;
                                tx_neg<=1'b0;
                            end else begin
                                tx_pos<=1'b0;
                                tx_neg<=1'b1;
                            end
                        end
                    end else begin
                        clk_div_cnt<=clk_div_cnt+1'b1;
                    end
                end

                ST_GAP: begin
                    // Enforce at least 4 bit periods in Null state
                    tx_pos<=1'b0;
                    tx_neg<=1'b0;
                    if (clk_div_cnt+1'b1>=gap_cycles_total) begin
                        clk_div_cnt<=16'd0;
                        tx_busy<=1'b0;
                        tx_done<=1'b1;
                        state<=ST_IDLE;
                    end else begin
                        clk_div_cnt<=clk_div_cnt+1'b1;
                    end
                end

                default: state<=ST_IDLE;
            endcase
        end
    end

endmodule
