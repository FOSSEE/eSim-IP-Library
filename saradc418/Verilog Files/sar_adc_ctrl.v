`timescale 1ns/1ps
// 8-bit Successive Approximation Register (SAR) ADC Controller RTL
// FSM: IDLE -> SAMPLE -> CONV (bit 7 down to 0) -> EOC -> IDLE
module sar_adc_ctrl (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire       comp,
    output reg        sample_en,
    output reg        eoc,
    output reg  [7:0] dac_code,
    output reg  [7:0] dout
);
    localparam [1:0] S_IDLE   = 2'd0,
                     S_SAMPLE = 2'd1,
                     S_CONV   = 2'd2,
                     S_EOC    = 2'd3;

    reg [1:0] state;
    reg [2:0] bit_idx;
    reg [7:0] trial_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= S_IDLE;
            bit_idx   <= 3'd7;
            trial_reg <= 8'd0;
            dac_code  <= 8'd0;
            dout      <= 8'd0;
            sample_en <= 1'b0;
            eoc       <= 1'b0;
        end else begin
            case (state)
                S_IDLE: begin
                    eoc       <= 1'b0;
                    sample_en <= 1'b0;
                    if (start) begin
                        sample_en <= 1'b1;
                        dac_code  <= 8'd0;
                        trial_reg <= 8'd0;
                        state     <= S_SAMPLE;
                    end
                end

                S_SAMPLE: begin
                    // Release S&H and preset MSB for first trial
                    sample_en <= 1'b0;
                    bit_idx   <= 3'd7;
                    trial_reg <= 8'b1000_0000;
                    dac_code  <= 8'b1000_0000;
                    state     <= S_CONV;
                end

                S_CONV: begin
                    // Keep current bit if Vin >= Vdac (comp == 1), else clear it
                    if (bit_idx == 3'd0) begin
                        if (comp) begin
                            dout     <= trial_reg;
                            dac_code <= trial_reg;
                        end else begin
                            dout     <= trial_reg & ~(8'd1 << bit_idx);
                            dac_code <= trial_reg & ~(8'd1 << bit_idx);
                        end
                        eoc   <= 1'b1;
                        state <= S_EOC;
                    end else begin
                        if (comp) begin
                            trial_reg <= trial_reg | (8'd1 << (bit_idx - 3'd1));
                            dac_code  <= trial_reg | (8'd1 << (bit_idx - 3'd1));
                        end else begin
                            trial_reg <= (trial_reg & ~(8'd1 << bit_idx)) | (8'd1 << (bit_idx - 3'd1));
                            dac_code  <= (trial_reg & ~(8'd1 << bit_idx)) | (8'd1 << (bit_idx - 3'd1));
                        end
                        bit_idx <= bit_idx - 3'd1;
                    end
                end

                S_EOC: begin
                    eoc <= 1'b0;
                    if (start) begin
                        sample_en <= 1'b1;
                        state     <= S_SAMPLE;
                    end else begin
                        state <= S_IDLE;
                    end
                end
            endcase
        end
    end
endmodule
