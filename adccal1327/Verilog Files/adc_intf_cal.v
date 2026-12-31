`timescale 1ns/1ps
// ADC Interface + Two-Point Digital Calibration Block RTL
// Corrects ADC offset (+error) and gain error using foreground two-point calibration:
//   cal_pt=0 (Vin=0):   latches offset_reg = raw_code
//   cal_pt=1 (Vin=FS):  computes Q8 gain = round((255 * 256) / (fs_raw - offset_reg))
// Normal mode: D_cal = clamp(((D_raw - offset_reg) * gain_q8 + 128) >>> 8, 0, 255)
module adc_intf_cal (
    input  wire       clk,
    input  wire       rst,
    input  wire       adc_valid,
    input  wire       cal_mode,
    input  wire       cal_pt,
    input  wire [7:0] raw_code,
    output reg  [7:0] cal_code,
    output reg        cal_valid,
    output reg        cal_done,
    output reg  [7:0] offset_reg,
    output reg  [8:0] gain_q8
);
    reg valid_d;
    wire valid_rise = adc_valid & ~valid_d;

    // Sequential restoring divider state for computing gain_q8 = (255<<8) / span
    reg        div_busy;
    reg [4:0]  div_cnt;
    reg [16:0] rem;
    reg [16:0] quot;
    reg [8:0]  denom;
    reg [16:0] numer_shift;
    reg [16:0] next_rem;

    reg signed [9:0]  diff;
    reg signed [19:0] prod;
    reg signed [11:0] scaled;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            valid_d    <= 1'b0;
            cal_code   <= 8'd0;
            cal_valid  <= 1'b0;
            cal_done   <= 1'b0;
            offset_reg <= 8'd0;
            gain_q8    <= 9'd256; // 1.0 in Q8
            div_busy   <= 1'b0;
            div_cnt    <= 5'd0;
            rem        <= 17'd0;
            quot       <= 17'd0;
            denom      <= 9'd1;
            numer_shift<= 17'd0;
        end else begin
            valid_d   <= adc_valid;
            cal_valid <= 1'b0;

            if (div_busy) begin
                next_rem = {rem[15:0], numer_shift[16]};
                numer_shift <= {numer_shift[15:0], 1'b0};
                if (next_rem >= {8'd0, denom}) begin
                    rem  <= next_rem - {8'd0, denom};
                    quot <= {quot[15:0], 1'b1};
                end else begin
                    rem  <= next_rem;
                    quot <= {quot[15:0], 1'b0};
                end
                if (div_cnt == 5'd16) begin
                    div_busy <= 1'b0;
                    // Rounding adjustment from final remainder
                    if ({quot[15:0], (next_rem >= {8'd0, denom})} > 17'd511)
                        gain_q8 <= 9'd511;
                    else
                        gain_q8 <= {quot[7:0], (next_rem >= {8'd0, denom})} + ((((next_rem >= {8'd0, denom}) ? (next_rem - {8'd0, denom}) : next_rem) << 1) >= {8'd0, denom} ? 9'd1 : 9'd0);
                    cal_done <= 1'b1;
                end else begin
                    div_cnt <= div_cnt + 5'd1;
                end
            end else if (valid_rise) begin
                if (cal_mode) begin
                    if (cal_pt == 1'b0) begin
                        offset_reg <= raw_code;
                        cal_done   <= 1'b0;
                    end else begin
                        // Start 17-bit / 9-bit restoring division: (255 << 8) / (raw - offset)
                        denom       <= (raw_code > offset_reg) ? {1'b0, (raw_code - offset_reg)} : 9'd1;
                        numer_shift <= 17'd65280; // 255 * 256
                        rem         <= 17'd0;
                        quot        <= 17'd0;
                        div_cnt     <= 5'd0;
                        div_busy    <= 1'b1;
                    end
                end else begin
                    // Apply offset + gain calibration with saturation
                    diff   = $signed({2'b00, raw_code}) - $signed({2'b00, offset_reg});
                    prod   = diff * $signed({1'b0, gain_q8});
                    scaled = (prod + 20'sd128) >>> 8;
                    if (scaled < 12'sd0)        cal_code <= 8'd0;
                    else if (scaled > 12'sd255) cal_code <= 8'd255;
                    else                        cal_code <= scaled[7:0];
                    cal_valid <= 1'b1;
                end
            end
        end
    end
endmodule
