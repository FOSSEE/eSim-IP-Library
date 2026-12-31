//==============================================================
// File    : nec_ir_tx.v
// Module  : nec_ir_tx
// Purpose : NEC IR protocol transmitter (frame + repeat code)
//
// NEC timing, in units of T = 562.5 us:
//   Leading burst : 16T mark, 8T space   (9 ms + 4.5 ms)
//   Logic '0'     : 1T mark,  1T space
//   Logic '1'     : 1T mark,  3T space
//   Stop burst    : 1T mark
//   Repeat code   : 16T mark, 4T space, 1T stop mark
// Frame (LSB first): addr, ~addr, cmd, ~cmd
//
// UNIT_CLKS    = clk cycles in 562.5 us  (CLK_FREQ * 562.5e-6)
// CARRIER_HALF = clk cycles in half a 38 kHz period
//                (CLK_FREQ / 76000)
// Defaults assume a 1 MHz clock.
//==============================================================
module nec_ir_tx #(
    parameter UNIT_CLKS    = 8,
    parameter CARRIER_HALF = 2
)(
    input        clk,
    input        rst,         // synchronous, active high
    input        start,       // 1-clk pulse: send addr/cmd frame
    input        repeat_req,  // 1-clk pulse: send repeat code
    input  [7:0] addr,
    input  [7:0] cmd,
    output reg   ir_env,      // un-modulated envelope (active high)
    output       ir_out,      // envelope AND 38 kHz carrier
    output reg   busy,
    output reg   done         // 1-clk pulse at end of frame
);

    localparam IDLE       = 3'd0;
    localparam LEAD_MARK  = 3'd1;
    localparam LEAD_SPACE = 3'd2;
    localparam BIT_MARK   = 3'd3;
    localparam BIT_SPACE  = 3'd4;
    localparam STOP_MARK  = 3'd5;

    reg [2:0]  state;
    reg [15:0] clk_cnt;
    reg [7:0]  unit_cnt;
    reg [31:0] shreg;
    reg [5:0]  bit_cnt;
    reg        is_rpt;

    wire unit_tick = (clk_cnt == UNIT_CLKS - 1);

    // ---------- 38 kHz carrier ----------
    reg [7:0] car_cnt;
    reg       carrier;
    always @(posedge clk) begin
        if (rst) begin
            car_cnt <= 8'd0;
            carrier <= 1'b0;
        end else if (car_cnt == CARRIER_HALF - 1) begin
            car_cnt <= 8'd0;
            carrier <= ~carrier;
        end else
            car_cnt <= car_cnt + 8'd1;
    end
    assign ir_out = ir_env & carrier;

    // ---------- main FSM ----------
    always @(posedge clk) begin
        done <= 1'b0;
        if (rst) begin
            state    <= IDLE;
            clk_cnt  <= 16'd0;
            unit_cnt <= 8'd0;
            shreg    <= 32'd0;
            bit_cnt  <= 6'd0;
            is_rpt   <= 1'b0;
            ir_env   <= 1'b0;
            busy     <= 1'b0;
        end else begin
            case (state)
            IDLE: begin
                ir_env   <= 1'b0;
                busy     <= 1'b0;
                clk_cnt  <= 16'd0;
                unit_cnt <= 8'd0;
                bit_cnt  <= 6'd0;
                if (start || repeat_req) begin
                    shreg  <= {~cmd, cmd, ~addr, addr};
                    is_rpt <= ~start;      // start has priority
                    ir_env <= 1'b1;
                    busy   <= 1'b1;
                    state  <= LEAD_MARK;
                end
            end
            default: begin
                if (unit_tick) clk_cnt <= 16'd0;
                else           clk_cnt <= clk_cnt + 16'd1;

                if (unit_tick) begin
                    unit_cnt <= unit_cnt + 8'd1;
                    case (state)
                    LEAD_MARK: if (unit_cnt == 8'd15) begin
                        state    <= LEAD_SPACE;
                        ir_env   <= 1'b0;
                        unit_cnt <= 8'd0;
                    end
                    LEAD_SPACE: if (unit_cnt == (is_rpt ? 8'd3 : 8'd7)) begin
                        unit_cnt <= 8'd0;
                        ir_env   <= 1'b1;
                        state    <= is_rpt ? STOP_MARK : BIT_MARK;
                    end
                    BIT_MARK: begin               // 1T mark
                        state    <= BIT_SPACE;
                        ir_env   <= 1'b0;
                        unit_cnt <= 8'd0;
                    end
                    BIT_SPACE: if (unit_cnt == (shreg[0] ? 8'd2 : 8'd0)) begin
                        unit_cnt <= 8'd0;
                        shreg    <= {1'b0, shreg[31:1]};
                        bit_cnt  <= bit_cnt + 6'd1;
                        ir_env   <= 1'b1;
                        state    <= (bit_cnt == 6'd31) ? STOP_MARK : BIT_MARK;
                    end
                    STOP_MARK: begin              // 1T final mark
                        state  <= IDLE;
                        ir_env <= 1'b0;
                        busy   <= 1'b0;
                        done   <= 1'b1;
                    end
                    default: state <= IDLE;
                    endcase
                end
            end
            endcase
        end
    end
endmodule
