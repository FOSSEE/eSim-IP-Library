// --- toa_unit.v ---
`timescale 1ns / 1ps

module toa_unit (
    input  wire        clk,
    input  wire        rst_n,          // Active-low reset
    input  wire        enable,         // IP enable
    input  wire        clear_status,   // Clear valid/timeout latches

    // Radar timing & detection inputs
    input  wire        tx_trig,        // Transmit / reference start pulse
    input  wire [11:0] rx_mag,         // 12-bit incoming signal magnitude
    input  wire [11:0] thresh_cfg,     // 12-bit detection threshold
    input  wire [15:0] min_toa_cfg,    // 16-bit min valid TOA cycles
    input  wire [15:0] max_toa_cfg,    // 16-bit max valid TOA cycles

    // Outputs
    output reg  [15:0] toa_counts,     // 16-bit captured TOA in clock cycles
    output reg  [11:0] peak_mag_latch, // 12-bit peak rx_mag in active window
    output reg         toa_valid,      // Valid TOA captured flag
    output reg         timeout_err,    // Window timeout error flag
    output reg         armed           // Active window status
);

    wire above_thresh = (rx_mag >= thresh_cfg);
    wire in_gate      = armed && (toa_counts >= min_toa_cfg) && (toa_counts <= max_toa_cfg);
    wire valid_hit    = in_gate && above_thresh && (!toa_valid);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            toa_counts     <= 16'd0;
            peak_mag_latch <= 12'd0;
            toa_valid      <= 1'b0;
            timeout_err    <= 1'b0;
            armed          <= 1'b0;
        end else begin
            if (clear_status) begin
                toa_valid      <= 1'b0;
                timeout_err    <= 1'b0;
                peak_mag_latch <= 12'd0;
            end

            if (!enable) begin
                armed      <= 1'b0;
                toa_counts <= 16'd0;
            end else if (tx_trig) begin
                armed          <= 1'b1;
                toa_counts     <= 16'd0;
                peak_mag_latch <= above_thresh ? rx_mag : 12'd0;
                toa_valid      <= 1'b0;
                timeout_err    <= 1'b0;
            end else if (armed) begin
                if (rx_mag > peak_mag_latch) begin
                    peak_mag_latch <= rx_mag;
                end

                if (valid_hit) begin
                    toa_valid <= 1'b1;
                    armed     <= 1'b0;
                end else if (toa_counts >= max_toa_cfg) begin
                    timeout_err <= 1'b1;
                    armed       <= 1'b0;
                end else begin
                    toa_counts <= toa_counts + 16'd1;
                end
            end
        end
    end

endmodule
