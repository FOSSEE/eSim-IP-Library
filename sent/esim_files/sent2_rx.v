`timescale 1ns/1ps

// Minimal SENT fast-channel receiver.
//
// It measures clock cycles between successive falling edges.
// A 56-tick interval identifies the synchronization pulse.
// Following intervals are decoded using:
//       nibble = measured_ticks - 12
//
// Because the interval is known only when the next falling edge arrives,
// the CRC nibble is decoded at the falling edge that starts the pause pulse.
module sent2_rx #(
    parameter integer TICK_CLKS = 10,
    parameter integer TOLERANCE_CLKS = 2
)(
    input  wire        clk,
    input  wire        reset,
    input  wire        sent_line,
    output reg  [3:0]  status_out,
    output reg  [23:0] data_out,
    output reg  [3:0]  crc_received,
    output reg         data_valid,
    output reg         crc_ok,
    output reg         timing_error,
    output reg         sync_detected,
    output reg  [15:0] measured_ticks_debug
);

    reg sent_d1;
    reg sent_d2;
    wire falling_edge = sent_d2 & ~sent_d1;

    reg [31:0] edge_clk_count;
    reg        have_first_edge;
    reg        receiving;
    reg [3:0]  nibble_index;

    reg [23:0] data_work;
    reg [3:0]  status_work;

    wire [3:0] calculated_crc;
    sent2_crc4 u_crc_check (
        .data_in(data_work),
        .crc_out(calculated_crc)
    );

    integer rounded_ticks;
    integer remainder_clks;
    integer ideal_clks;
    integer error_clks;
    reg [3:0] decoded_nibble;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            sent_d1 <= 1'b1;
            sent_d2 <= 1'b1;
        end else begin
            sent_d1 <= sent_line;
            sent_d2 <= sent_d1;
        end
    end

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            edge_clk_count       <= 32'd0;
            have_first_edge      <= 1'b0;
            receiving            <= 1'b0;
            nibble_index         <= 4'd0;
            data_work            <= 24'd0;
            status_work          <= 4'd0;
            status_out           <= 4'd0;
            data_out             <= 24'd0;
            crc_received         <= 4'd0;
            data_valid           <= 1'b0;
            crc_ok               <= 1'b0;
            timing_error         <= 1'b0;
            sync_detected        <= 1'b0;
            measured_ticks_debug <= 16'd0;
        end else begin
            data_valid    <= 1'b0;
            sync_detected <= 1'b0;

            if (have_first_edge)
                edge_clk_count <= edge_clk_count + 1'b1;

            if (falling_edge) begin
                if (!have_first_edge) begin
                    have_first_edge <= 1'b1;
                    edge_clk_count  <= 32'd0;
                end else begin
                    // Round measured clocks to the nearest whole SENT tick.
                    rounded_ticks = (edge_clk_count + (TICK_CLKS/2)) / TICK_CLKS;
                    ideal_clks    = rounded_ticks * TICK_CLKS;

                    if (edge_clk_count >= ideal_clks)
                        error_clks = edge_clk_count - ideal_clks;
                    else
                        error_clks = ideal_clks - edge_clk_count;

                    measured_ticks_debug <= rounded_ticks[15:0];
                    edge_clk_count <= 32'd0;

                    if (error_clks > TOLERANCE_CLKS) begin
                        timing_error <= 1'b1;
                        receiving    <= 1'b0;
                    end else if ((rounded_ticks >= 55) &&
                                 (rounded_ticks <= 57)) begin
                        // Synchronization/calibration interval.
                        receiving     <= 1'b1;
                        nibble_index  <= 4'd0;
                        data_work     <= 24'd0;
                        status_work   <= 4'd0;
                        timing_error  <= 1'b0;
                        sync_detected <= 1'b1;
                    end else if (receiving) begin
                        if ((rounded_ticks >= 12) &&
                            (rounded_ticks <= 27)) begin
                            decoded_nibble = rounded_ticks - 12;

                            case (nibble_index)
                                4'd0: status_work       <= decoded_nibble;
                                4'd1: data_work[23:20]  <= decoded_nibble;
                                4'd2: data_work[19:16]  <= decoded_nibble;
                                4'd3: data_work[15:12]  <= decoded_nibble;
                                4'd4: data_work[11:8]   <= decoded_nibble;
                                4'd5: data_work[7:4]    <= decoded_nibble;
                                4'd6: data_work[3:0]    <= decoded_nibble;

                                4'd7: begin
                                    crc_received <= decoded_nibble;
                                    status_out   <= status_work;
                                    data_out     <= data_work;
                                    data_valid   <= 1'b1;
                                    crc_ok       <= (decoded_nibble == calculated_crc);
                                    receiving    <= 1'b0;
                                end
                                default: receiving <= 1'b0;
                            endcase

                            if (nibble_index < 4'd7)
                                nibble_index <= nibble_index + 1'b1;
                        end else begin
                            timing_error <= 1'b1;
                            receiving    <= 1'b0;
                        end
                    end
                end
            end
        end
    end

endmodule
