`timescale 1ns/1ps
// Sample-and-Hold Controller RTL with Break-Before-Make Non-Overlapping Timing
// Programmable acquisition time via acq_sel[1:0]: 4, 8, 12, or 16 clk cycles.
// FSM: ACQ -> GUARD1 -> HOLD -> SOC -> WAIT_EOC -> GUARD2 -> ACQ
module sh_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire       eoc,
    input  wire [1:0] acq_sel,
    output reg        sw_track,
    output reg        sw_hold,
    output reg        soc_adc,
    output reg  [2:0] state_out
);
    localparam [2:0] S_ACQ    = 3'd0,
                     S_GUARD1 = 3'd1,
                     S_HOLD   = 3'd2,
                     S_SOC    = 3'd3,
                     S_WAIT   = 3'd4,
                     S_GUARD2 = 3'd5;

    reg [4:0] cnt;
    wire [4:0] acq_target = (acq_sel == 2'd0) ? 5'd3  :
                            (acq_sel == 2'd1) ? 5'd7  :
                            (acq_sel == 2'd2) ? 5'd11 : 5'd15;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state_out <= S_ACQ;
            cnt       <= 5'd0;
            sw_track  <= 1'b1;
            sw_hold   <= 1'b0;
            soc_adc   <= 1'b0;
        end else begin
            soc_adc <= 1'b0;
            case (state_out)
                S_ACQ: begin
                    sw_track <= 1'b1;
                    sw_hold  <= 1'b0;
                    if (cnt >= acq_target) begin
                        cnt       <= 5'd0;
                        sw_track  <= 1'b0; // Break before make
                        state_out <= S_GUARD1;
                    end else begin
                        cnt <= cnt + 5'd1;
                    end
                end

                S_GUARD1: begin
                    // Non-overlapping dead-time: both switches OFF
                    sw_track <= 1'b0;
                    sw_hold  <= 1'b0;
                    if (cnt >= 5'd1) begin
                        cnt       <= 5'd0;
                        sw_hold   <= 1'b1;
                        state_out <= S_HOLD;
                    end else begin
                        cnt <= cnt + 5'd1;
                    end
                end

                S_HOLD: begin
                    // Aperture settle before asserting ADC start-of-conversion
                    sw_track  <= 1'b0;
                    sw_hold   <= 1'b1;
                    soc_adc   <= 1'b1;
                    state_out <= S_SOC;
                end

                S_SOC: begin
                    sw_track  <= 1'b0;
                    sw_hold   <= 1'b1;
                    state_out <= S_WAIT;
                end

                S_WAIT: begin
                    sw_track <= 1'b0;
                    sw_hold  <= 1'b1;
                    if (eoc) begin
                        sw_hold   <= 1'b0; // Break before make back to ACQ
                        cnt       <= 5'd0;
                        state_out <= S_GUARD2;
                    end
                end

                S_GUARD2: begin
                    sw_track <= 1'b0;
                    sw_hold  <= 1'b0;
                    if (cnt >= 5'd1) begin
                        cnt       <= 5'd0;
                        sw_track  <= 1'b1;
                        state_out <= S_ACQ;
                    end else begin
                        cnt <= cnt + 5'd1;
                    end
                end

                default: state_out <= S_ACQ;
            endcase
        end
    end
endmodule
