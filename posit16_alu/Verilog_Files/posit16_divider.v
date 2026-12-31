//=============================================================================
// POSIT16 Sequential Divider
// Latency: 1 (init) + 22 (loop) + 1 (finalize) = 24 cycles
//=============================================================================

module posit16_divider (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               start,
    input  wire [15:0]        a,
    input  wire [15:0]        b,
    output reg  [15:0]        y,
    output reg                done,
    output wire nar
);
    assign nar = nar_r;
    wire              za, na, sa, zb, nb, sb;
    wire signed [8:0] ea, eb;
    wire [23:0]       ma, mb;

    posit16_decode ua (.p_in(a), .zero(za), .nar(na), .sign(sa),
                       .scale(ea), .sig(ma));
    posit16_decode ub (.p_in(b), .zero(zb), .nar(nb), .sign(sb),
                       .scale(eb), .sig(mb));

    localparam IDLE = 2'd0;
    localparam LOOP = 2'd1;
    localparam FIN  = 2'd2;

    reg [1:0]        state;
    reg [4:0]        iter;
    reg [24:0]       r;
    reg [22:0]       q;
    reg signed [8:0] ea_r, eb_r;
    reg              sign_r;
    reg              zero_r;
    reg              nar_r;
    reg              ma_lt_mb;

    // Final significand and scale
    wire [23:0]       sig_out = ma_lt_mb ? {q, 1'b0} : {1'b0, q};
    wire signed [8:0] scale_out = ea_r - eb_r - (ma_lt_mb ? 9'sd1 : 9'sd0);

    wire [15:0] y_enc;
    posit16_encode ue (
        .is_zero (zero_r),
        .is_nar  (nar_r),
        .sign_in (sign_r),
        .scale_in(scale_out),
        .sig_in  (sig_out),
        .p_out   (y_enc)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state    <= IDLE;
            done     <= 1'b0;
            y        <= 16'h0;
            iter     <= 5'd0;
            r        <= 25'd0;
            q        <= 23'd0;
            ea_r     <= 9'sd0;
            eb_r     <= 9'sd0;
            sign_r   <= 1'b0;
            zero_r   <= 1'b0;
            nar_r    <= 1'b0;
            ma_lt_mb <= 1'b0;
        end else begin
            case (state)
                IDLE: begin
                    done <= 1'b0;
                    if (start) begin
                        ea_r   <= ea;
                        eb_r   <= eb;
                        sign_r <= sa ^ sb;
                        zero_r <= (za || zb) && !(zb && !za);
                        nar_r  <= na || nb || zb;

                        if (ma >= mb) begin
                            ma_lt_mb <= 1'b0;
                            q[22]    <= 1'b1;
                            r        <= {1'b0, ma} - {1'b0, mb};
                        end else begin
                            ma_lt_mb <= 1'b1;
                            q[22]    <= 1'b0;
                            r        <= {1'b0, ma};
                        end
                        iter  <= 5'd21;
                        state <= LOOP;
                    end
                end

                LOOP: begin
                    if ({r[23:0], 1'b0} >= {1'b0, mb}) begin
                        r <= {r[23:0], 1'b0} - {1'b0, mb};
                        q[iter] <= 1'b1;
                    end else begin
                        r <= {r[23:0], 1'b0};
                        q[iter] <= 1'b0;
                    end

                    if (iter == 5'd0) state <= FIN;
                    else              iter  <= iter - 5'd1;
                end

                FIN: begin
                    y     <= y_enc;
                    done  <= 1'b1;
                    state <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule