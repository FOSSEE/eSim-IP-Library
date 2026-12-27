//=============================================================================
// DSPX-POSIT16 : Top-Level POSIT16 Arithmetic Unit
// Ops: 000=add, 001=sub, 010=mul, 011=div, 100=cmp
//=============================================================================

module dsp_posit16_unit (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [2:0]  op,
    input  wire [15:0] a,
    input  wire [15:0] b,
    output reg  [15:0] y,
    output reg         cmp_gt,
    output reg         cmp_eq,
    output reg         cmp_lt,
    output reg         zero_out,
    output reg         nar_out,
    output reg         done
);
    wire [15:0] y_addsub, y_mul, y_div;
    wire        gt_w, eq_w, lt_w;
    wire        div_done;

    wire sub_flag = (op == 3'b001);

    posit16_adder u_add (
        .a(a), .b(b), .sub(sub_flag), .y(y_addsub)
    );

    posit16_multiplier u_mul (
        .a(a), .b(b), .y(y_mul)
    );

    posit16_comparator u_cmp (
        .a(a), .b(b), .gt(gt_w), .eq(eq_w), .lt(lt_w)
    );

    wire div_start = start && (op == 3'b011);

    posit16_divider u_div (
        .clk(clk), .rst_n(rst_n), .start(div_start),
        .a(a), .b(b), .y(y_div), .done(div_done), .nar(div_nar)
    );

    // Flags for zero/NaR detection
    wire za, na, zb, nb;
    posit16_decode ua (.p_in(a), .zero(za), .nar(na), .sign(),
                       .scale(), .sig());
    posit16_decode ub (.p_in(b), .zero(zb), .nar(nb), .sign(),
                       .scale(), .sig());

    localparam T_IDLE = 2'd0;
    localparam T_DIV  = 2'd1;
    localparam T_DONE = 2'd2;

    reg [1:0] state;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state    <= T_IDLE;
            done     <= 1'b0;
            y        <= 16'h0;
            cmp_gt   <= 1'b0;
            cmp_eq   <= 1'b0;
            cmp_lt   <= 1'b0;
            zero_out <= 1'b0;
            nar_out  <= 1'b0;
        end else begin
            done <= 1'b0;
            case (state)
                T_IDLE: begin
                    if (start) begin
                        nar_out <= na || nb;
                        case (op)
                            3'b000, 3'b001: begin
                                y        <= y_addsub;
                                zero_out <= (y_addsub == 16'h0000) || za || zb;
                                cmp_gt <= 1'b0; cmp_eq <= 1'b0; cmp_lt <= 1'b0;
                                state  <= T_DONE;
                            end
                            3'b010: begin
                                y        <= y_mul;
                                zero_out <= za || zb;
                                cmp_gt <= 1'b0; cmp_eq <= 1'b0; cmp_lt <= 1'b0;
                                state  <= T_DONE;
                            end
                            3'b100: begin
                                y        <= 16'h0;
                                zero_out <= eq_w;
                                cmp_gt   <= gt_w;
                                cmp_eq   <= eq_w;
                                cmp_lt   <= lt_w;
                                state    <= T_DONE;
                            end
                            3'b011: begin
                                state <= T_DIV;
                            end
                            default: begin
                                y <= 16'h0;
                                state <= T_DONE;
                            end
                        endcase
                    end
                end

                T_DIV: begin
                    if (div_done) begin
                        y        <= y_div;
                        zero_out <= za || zb;
                        nar_out <= div_nar;
                        cmp_gt <= 1'b0; cmp_eq <= 1'b0; cmp_lt <= 1'b0;
                        state  <= T_DONE;
                    end
                end

                T_DONE: begin
                    done  <= 1'b1;
                    state <= T_IDLE;
                end

                default: state <= T_IDLE;
            endcase
        end
    end
endmodule