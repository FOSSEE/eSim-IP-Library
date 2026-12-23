`timescale 1ns/1ps

// Minimal SENT fast-channel transmitter.
//
// Frame:
//   Sync/calibration: 56 ticks
//   Status nibble
//   Six data nibbles
//   CRC nibble
//   Pause pulse
//
// Every symbol starts LOW for LOW_TICKS ticks.
// Total symbol length:
//   Sync  = 56 ticks
//   Nibble = 12 + nibble_value ticks
//
// TICK_CLKS is deliberately parameterized:
//   - use a small number such as 10 for fast simulation
//   - choose the required divider for a physical clock later
module sent2_tx #(
    parameter integer TICK_CLKS = 10,
    parameter integer LOW_TICKS = 5,
    parameter integer PAUSE_TICKS = 20
)(
    input  wire        clk,
    input  wire        reset,
    input  wire [3:0]  status_in,
    input  wire [23:0] data_in,
    output reg         sent_line,
    output reg         frame_active,
    output reg  [3:0]  crc_debug
);

    localparam [3:0]
        SYM_SYNC   = 4'd0,
        SYM_STATUS = 4'd1,
        SYM_D5     = 4'd2,
        SYM_D4     = 4'd3,
        SYM_D3     = 4'd4,
        SYM_D2     = 4'd5,
        SYM_D1     = 4'd6,
        SYM_D0     = 4'd7,
        SYM_CRC    = 4'd8,
        SYM_PAUSE  = 4'd9;

    wire [3:0] crc_value;

    sent2_crc4 u_crc (
        .data_in(data_in),
        .crc_out(crc_value)
    );

    reg [3:0] symbol_index;
    reg [15:0] clk_count;
    reg [15:0] tick_count;
    reg [15:0] total_ticks;

    function [3:0] selected_nibble;
        input [3:0] index;
        begin
            case (index)
                SYM_STATUS: selected_nibble = status_in;
                SYM_D5:     selected_nibble = data_in[23:20];
                SYM_D4:     selected_nibble = data_in[19:16];
                SYM_D3:     selected_nibble = data_in[15:12];
                SYM_D2:     selected_nibble = data_in[11:8];
                SYM_D1:     selected_nibble = data_in[7:4];
                SYM_D0:     selected_nibble = data_in[3:0];
                SYM_CRC:    selected_nibble = crc_value;
                default:    selected_nibble = 4'h0;
            endcase
        end
    endfunction

    function [15:0] symbol_total_ticks;
        input [3:0] index;
        input [3:0] nibble;
        begin
            if (index == SYM_SYNC)
                symbol_total_ticks = 16'd56;
            else if (index == SYM_PAUSE)
                symbol_total_ticks = PAUSE_TICKS;
            else
                symbol_total_ticks = 16'd12 + nibble;
        end
    endfunction

    wire [3:0] current_nibble = selected_nibble(symbol_index);
    wire [15:0] current_total = symbol_total_ticks(symbol_index, current_nibble);

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            sent_line   <= 1'b1;
            frame_active <= 1'b0;
            symbol_index <= SYM_SYNC;
            clk_count    <= 16'd0;
            tick_count   <= 16'd0;
            total_ticks  <= 16'd56;
            crc_debug    <= 4'd0;
        end else begin
            frame_active <= 1'b1;
            crc_debug <= crc_value;

            // Output level for the current tick.
            if (tick_count < LOW_TICKS)
                sent_line <= 1'b0;
            else
                sent_line <= 1'b1;

            if (clk_count == TICK_CLKS - 1) begin
                clk_count <= 16'd0;

                if (tick_count == total_ticks - 1) begin
                    tick_count <= 16'd0;

                    if (symbol_index == SYM_PAUSE)
                        symbol_index <= SYM_SYNC;
                    else
                        symbol_index <= symbol_index + 1'b1;

                    if (symbol_index == SYM_PAUSE)
                        total_ticks <= 16'd56;
                    else
                        total_ticks <= symbol_total_ticks(
                            symbol_index + 1'b1,
                            selected_nibble(symbol_index + 1'b1)
                        );
                end else begin
                    tick_count <= tick_count + 1'b1;
                end
            end else begin
                clk_count <= clk_count + 1'b1;
            end
        end
    end

endmodule
