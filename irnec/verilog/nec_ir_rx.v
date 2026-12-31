//==============================================================
// File    : nec_ir_rx.v
// Module  : nec_ir_rx
// Purpose : NEC IR protocol receiver / decoder
//
// ir_in is the demodulated envelope (HIGH during a mark).
// A TSOP-style receiver idles HIGH and pulls LOW during a mark,
// so set INVERT_INPUT = 1 for it.
//
// Pulse widths are measured in clk cycles and checked against
// windows around the nominal NEC values (T = UNIT_CLKS).
// Outputs: addr, cmd, data_valid (1-clk pulse), repeat_flag
// (1-clk pulse on a repeat code), error (1-clk pulse on a bad
// pulse width, timeout or failed complement check).
//==============================================================
module nec_ir_rx #(
    parameter UNIT_CLKS    = 8,
    parameter INVERT_INPUT = 0
)(
    input            clk,
    input            rst,
    input            ir_in,
    output reg [7:0] addr,
    output reg [7:0] cmd,
    output reg       data_valid,
    output reg       repeat_flag,
    output reg       error
);

    localparam U = UNIT_CLKS;

    // timing windows (clk cycles)
    localparam LM_MIN = 12 * U;          // leading mark  ~16T
    localparam LM_MAX = 20 * U;
    localparam LS_MIN = 6 * U;           // leading space ~8T
    localparam LS_MAX = 10 * U;
    localparam RS_MIN = 3 * U;           // repeat space  ~4T
    localparam RS_MAX = 5 * U;
    localparam M_MIN  = U / 2;           // bit/stop mark ~1T
    localparam M_MAX  = U + U / 2;
    localparam S0_MIN = U / 2;           // '0' space ~1T
    localparam S0_MAX = U + U / 2;
    localparam S1_MIN = 2 * U + U / 2;   // '1' space ~3T
    localparam S1_MAX = 3 * U + U / 2;
    localparam TMO    = 24 * U;          // generic timeout

    localparam IDLE       = 3'd0;
    localparam LEAD_MARK  = 3'd1;
    localparam LEAD_SPACE = 3'd2;
    localparam BIT_MARK   = 3'd3;
    localparam BIT_SPACE  = 3'd4;
    localparam STOP_MARK  = 3'd5;

    // synchroniser + edge detect
    reg s1, s2, prev;
    wire in_s = (INVERT_INPUT != 0) ? ~s2 : s2;
    wire rise =  in_s & ~prev;
    wire fall = ~in_s &  prev;

    reg [2:0]  state;
    reg [19:0] cnt;
    reg [31:0] shreg;
    reg [5:0]  bit_cnt;
    reg        rpt_pend;

    always @(posedge clk) begin
        s1   <= ir_in;
        s2   <= s1;
        prev <= in_s;
    end

    always @(posedge clk) begin
        data_valid  <= 1'b0;
        repeat_flag <= 1'b0;
        error       <= 1'b0;

        if (rst) begin
            state    <= IDLE;
            cnt      <= 20'd0;
            shreg    <= 32'd0;
            bit_cnt  <= 6'd0;
            rpt_pend <= 1'b0;
            addr     <= 8'd0;
            cmd      <= 8'd0;
        end else begin
            // width counter: restart on every edge
            if (rise || fall) cnt <= 20'd0;
            else if (cnt < 20'hFFFFF) cnt <= cnt + 20'd1;

            case (state)
            IDLE: if (rise) begin
                state    <= LEAD_MARK;
                rpt_pend <= 1'b0;
                bit_cnt  <= 6'd0;
            end

            LEAD_MARK:
                if (fall) begin
                    if (cnt >= LM_MIN && cnt <= LM_MAX) state <= LEAD_SPACE;
                    else begin state <= IDLE; error <= 1'b1; end
                end else if (cnt > TMO) begin state <= IDLE; error <= 1'b1; end

            LEAD_SPACE:
                if (rise) begin
                    if (cnt >= LS_MIN && cnt <= LS_MAX) begin
                        state <= BIT_MARK;
                    end else if (cnt >= RS_MIN && cnt <= RS_MAX) begin
                        rpt_pend <= 1'b1;
                        state    <= STOP_MARK;
                    end else begin state <= IDLE; error <= 1'b1; end
                end else if (cnt > TMO) begin state <= IDLE; error <= 1'b1; end

            BIT_MARK:
                if (fall) begin
                    if (cnt >= M_MIN && cnt <= M_MAX) state <= BIT_SPACE;
                    else begin state <= IDLE; error <= 1'b1; end
                end else if (cnt > TMO) begin state <= IDLE; error <= 1'b1; end

            BIT_SPACE:
                if (rise) begin
                    if ((cnt >= S0_MIN && cnt <= S0_MAX) ||
                        (cnt >= S1_MIN && cnt <= S1_MAX)) begin
                        // LSB first -> shift in from the top
                        shreg   <= {(cnt >= S1_MIN), shreg[31:1]};
                        bit_cnt <= bit_cnt + 6'd1;
                        state   <= (bit_cnt == 6'd31) ? STOP_MARK : BIT_MARK;
                    end else begin state <= IDLE; error <= 1'b1; end
                end else if (cnt > TMO) begin state <= IDLE; error <= 1'b1; end

            STOP_MARK:
                if (fall) begin
                    state <= IDLE;
                    if (cnt < M_MIN || cnt > M_MAX)
                        error <= 1'b1;
                    else if (rpt_pend)
                        repeat_flag <= 1'b1;
                    else if ((shreg[7:0]   ^ shreg[15:8])  == 8'hFF &&
                             (shreg[23:16] ^ shreg[31:24]) == 8'hFF) begin
                        addr       <= shreg[7:0];
                        cmd        <= shreg[23:16];
                        data_valid <= 1'b1;
                    end else
                        error <= 1'b1;
                end else if (cnt > TMO) begin state <= IDLE; error <= 1'b1; end

            default: state <= IDLE;
            endcase
        end
    end
endmodule
