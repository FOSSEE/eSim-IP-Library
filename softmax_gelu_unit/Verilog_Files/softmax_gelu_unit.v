//=====================================================================
// Dual-mode Softmax / GELU — ngveri-hardened (no generate, no signed
// on ports/internal wires, explicit literal widths only)
//   mode = 0 : Softmax over 4 lanes (Q4.12)
//   mode = 1 : GELU(x) = x * sigmoid(1.702*x)
//=====================================================================
`timescale 1ns / 1ps

//---------------------------------------------------------------------
// Top : dual-mode FSM with serialized 16-bit lane interface
//   4 × 16-bit writes in, 4 × 16-bit reads out
//   mode = 0 : Softmax over 4 lanes (Q4.12)
//   mode = 1 : GELU(x) = x * sigmoid(1.702*x)
//---------------------------------------------------------------------
module softmax_gelu_unit (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        mode,
    input  wire        in_we,
    input  wire [15:0] x_in,
    output reg  [15:0] y_out,
    output wire        out_valid,
    output wire        busy,
    output wire        done
);

    localparam IDLE = 3'd0, S1 = 3'd1, S2 = 3'd2,
               S3   = 3'd3, S4 = 3'd4,
               SOUT = 3'd5, DN = 3'd6;

    reg [2:0]  state;
    reg        mode_reg;

    // ----- input shift register and write counter -------------------
    reg [63:0] shift_in;
    reg [1:0]  wr_cnt;
    reg [63:0] x_reg;

    // ----- output shift register and read counter -------------------
    reg [63:0] y_reg;
    reg [1:0]  out_cnt;

    // ----- lane views of x_reg -------------------------------------
    wire [15:0] xr0 = x_reg[15:0];
    wire [15:0] xr1 = x_reg[31:16];
    wire [15:0] xr2 = x_reg[47:32];
    wire [15:0] xr3 = x_reg[63:48];

    // ----- status --------------------------------------------------
    assign busy      = (state != IDLE);
    assign done      = (state == DN);
    assign out_valid = ((state == SOUT) && (out_cnt != 2'd0)) || (state == DN);

    // ----- z = 1.702 * x (signed) ----------------------------------
    wire signed [31:0] z0p = $signed(xr0) * 32'sd6971;
    wire signed [31:0] z1p = $signed(xr1) * 32'sd6971;
    wire signed [31:0] z2p = $signed(xr2) * 32'sd6971;
    wire signed [31:0] z3p = $signed(xr3) * 32'sd6971;
    wire signed [31:0] z0s = z0p >>> 12;
    wire signed [31:0] z1s = z1p >>> 12;
    wire signed [31:0] z2s = z2p >>> 12;
    wire signed [31:0] z3s = z3p >>> 12;

    wire [15:0] z0 = (z0s >  32'sd32767) ? 16'd32767 :
                     (z0s < -32'sd32768) ? 16'd32768 : z0s[15:0];
    wire [15:0] z1 = (z1s >  32'sd32767) ? 16'd32767 :
                     (z1s < -32'sd32768) ? 16'd32768 : z1s[15:0];
    wire [15:0] z2 = (z2s >  32'sd32767) ? 16'd32767 :
                     (z2s < -32'sd32768) ? 16'd32768 : z2s[15:0];
    wire [15:0] z3 = (z3s >  32'sd32767) ? 16'd32767 :
                     (z3s < -32'sd32768) ? 16'd32768 : z3s[15:0];

    // ----- max tree -------------------------------------------------
    wire signed [15:0] xs0 = $signed(xr0);
    wire signed [15:0] xs1 = $signed(xr1);
    wire signed [15:0] xs2 = $signed(xr2);
    wire signed [15:0] xs3 = $signed(xr3);
    wire signed [15:0] m01 = (xs0 > xs1) ? xs0 : xs1;
    wire signed [15:0] m23 = (xs2 > xs3) ? xs2 : xs3;
    wire signed [15:0] max_comb = (m01 > m23) ? m01 : m23;

    // ----- u = max - x per lane ------------------------------------
    wire signed [16:0] d0 = {max_comb[15], max_comb} - {xs0[15], xs0};
    wire signed [16:0] d1 = {max_comb[15], max_comb} - {xs1[15], xs1};
    wire signed [16:0] d2 = {max_comb[15], max_comb} - {xs2[15], xs2};
    wire signed [16:0] d3 = {max_comb[15], max_comb} - {xs3[15], xs3};
    wire [15:0] u0 = (d0 > 17'sd32767) ? 16'd32767 : d0[15:0];
    wire [15:0] u1 = (d1 > 17'sd32767) ? 16'd32767 : d1[15:0];
    wire [15:0] u2 = (d2 > 17'sd32767) ? 16'd32767 : d2[15:0];
    wire [15:0] u3 = (d3 > 17'sd32767) ? 16'd32767 : d3[15:0];

    // ----- pipeline registers ---------------------------------------
    reg signed [15:0] max_reg;
    reg        [15:0] zr0, zr1, zr2, zr3;
    reg        [15:0] er0, er1, er2, er3;
    reg        [15:0] sr0, sr1, sr2, sr3;
    reg        [15:0] invsum_reg;

    // ----- |z| and sign for GELU path -------------------------------
    wire zg0 = zr0[15]; wire [15:0] za0 = zg0 ? (~zr0 + 16'd1) : {1'b0, zr0[14:0]};
    wire zg1 = zr1[15]; wire [15:0] za1 = zg1 ? (~zr1 + 16'd1) : {1'b0, zr1[14:0]};
    wire zg2 = zr2[15]; wire [15:0] za2 = zg2 ? (~zr2 + 16'd1) : {1'b0, zr2[14:0]};
    wire zg3 = zr3[15]; wire [15:0] za3 = zg3 ? (~zr3 + 16'd1) : {1'b0, zr3[14:0]};

    // ----- exp engine input mux -------------------------------------
    wire [15:0] eu0 = mode_reg ? za0 : u0;
    wire [15:0] eu1 = mode_reg ? za1 : u1;
    wire [15:0] eu2 = mode_reg ? za2 : u2;
    wire [15:0] eu3 = mode_reg ? za3 : u3;

    wire [15:0] eo0, eo1, eo2, eo3;
    exp_engine ue0 (.u(eu0), .exp_u(eo0));
    exp_engine ue1 (.u(eu1), .exp_u(eo1));
    exp_engine ue2 (.u(eu2), .exp_u(eo2));
    exp_engine ue3 (.u(eu3), .exp_u(eo3));

    // ----- softmax sum ----------------------------------------------
    wire [19:0] sum_comb = ({4'b0, er0} >> 3) + ({4'b0, er1} >> 3)
                         + ({4'b0, er2} >> 3) + ({4'b0, er3} >> 3);
    wire        sum_sh   = (sum_comb >= 20'd8192);
    wire [15:0] sum_norm = sum_sh ? sum_comb[16:1] : sum_comb[15:0];

    wire [15:0] eq0 = er0 >> 3;
    wire [15:0] eq1 = er1 >> 3;
    wire [15:0] eq2 = er2 >> 3;
    wire [15:0] eq3 = er3 >> 3;
    wire [15:0] dg0 = 16'd4096 + eq0;
    wire [15:0] dg1 = 16'd4096 + eq1;
    wire [15:0] dg2 = 16'd4096 + eq2;
    wire [15:0] dg3 = 16'd4096 + eq3;

    wire [15:0] ri0 = mode_reg ? dg0 : sum_norm;
    wire [15:0] ri1 = mode_reg ? dg1 : 16'd4096;
    wire [15:0] ri2 = mode_reg ? dg2 : 16'd4096;
    wire [15:0] ri3 = mode_reg ? dg3 : 16'd4096;

    wire [15:0] ro0, ro1, ro2, ro3;
    recip_engine ur0 (.d(ri0), .inv_d(ro0));
    recip_engine ur1 (.d(ri1), .inv_d(ro1));
    recip_engine ur2 (.d(ri2), .inv_d(ro2));
    recip_engine ur3 (.d(ri3), .inv_d(ro3));

    wire [15:0] invsum_comb = sum_sh ? (ro0 >> 1) : ro0;

    // ----- sigmoid numerator for GELU -------------------------------
    wire [31:0] pn0 = {16'b0, eq0} * {16'b0, ro0};
    wire [31:0] pn1 = {16'b0, eq1} * {16'b0, ro1};
    wire [31:0] pn2 = {16'b0, eq2} * {16'b0, ro2};
    wire [31:0] pn3 = {16'b0, eq3} * {16'b0, ro3};
    wire [15:0] sc0 = zg0 ? pn0[27:12] : ro0;
    wire [15:0] sc1 = zg1 ? pn1[27:12] : ro1;
    wire [15:0] sc2 = zg2 ? pn2[27:12] : ro2;
    wire [15:0] sc3 = zg3 ? pn3[27:12] : ro3;

    // ----- final per-lane y (combinational) -------------------------
    wire [31:0] psm0 = {16'b0, eq0} * {16'b0, invsum_reg};
    wire [31:0] psm1 = {16'b0, eq1} * {16'b0, invsum_reg};
    wire [31:0] psm2 = {16'b0, eq2} * {16'b0, invsum_reg};
    wire [31:0] psm3 = {16'b0, eq3} * {16'b0, invsum_reg};

    wire xg0 = xr0[15]; wire [15:0] xa0 = xg0 ? (~xr0 + 16'd1) : {1'b0, xr0[14:0]};
    wire xg1 = xr1[15]; wire [15:0] xa1 = xg1 ? (~xr1 + 16'd1) : {1'b0, xr1[14:0]};
    wire xg2 = xr2[15]; wire [15:0] xa2 = xg2 ? (~xr2 + 16'd1) : {1'b0, xr2[14:0]};
    wire xg3 = xr3[15]; wire [15:0] xa3 = xg3 ? (~xr3 + 16'd1) : {1'b0, xr3[14:0]};
    wire [31:0] pgl0 = {16'b0, xa0} * {16'b0, sr0};
    wire [31:0] pgl1 = {16'b0, xa1} * {16'b0, sr1};
    wire [31:0] pgl2 = {16'b0, xa2} * {16'b0, sr2};
    wire [31:0] pgl3 = {16'b0, xa3} * {16'b0, sr3};
    wire [15:0] gm0 = pgl0[27:12];
    wire [15:0] gm1 = pgl1[27:12];
    wire [15:0] gm2 = pgl2[27:12];
    wire [15:0] gm3 = pgl3[27:12];
    wire [15:0] yg0 = xg0 ? (~gm0 + 16'd1) : gm0;
    wire [15:0] yg1 = xg1 ? (~gm1 + 16'd1) : gm1;
    wire [15:0] yg2 = xg2 ? (~gm2 + 16'd1) : gm2;
    wire [15:0] yg3 = xg3 ? (~gm3 + 16'd1) : gm3;

    wire [15:0] yv0 = mode_reg ? yg0 : psm0[27:12];
    wire [15:0] yv1 = mode_reg ? yg1 : psm1[27:12];
    wire [15:0] yv2 = mode_reg ? yg2 : psm2[27:12];
    wire [15:0] yv3 = mode_reg ? yg3 : psm3[27:12];

    // ----- FSM + shift registers ------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state      <= IDLE;
            mode_reg   <= 1'b0;
            shift_in   <= 64'd0;
            wr_cnt     <= 2'd0;
            x_reg      <= 64'd0;
            y_reg      <= 64'd0;
            out_cnt    <= 2'd0;
            y_out      <= 16'd0;
            max_reg    <= 16'd0;
            invsum_reg <= 16'd0;
            zr0 <= 0; zr1 <= 0; zr2 <= 0; zr3 <= 0;
            er0 <= 0; er1 <= 0; er2 <= 0; er3 <= 0;
            sr0 <= 0; sr1 <= 0; sr2 <= 0; sr3 <= 0;
        end else begin
            case (state)
                IDLE: begin
                    if (in_we) begin
                        shift_in <= {x_in, shift_in[63:16]};
                        wr_cnt   <= wr_cnt + 2'd1;
                        if (wr_cnt == 2'd3) begin
                            x_reg    <= {x_in, shift_in[63:16]};
                            mode_reg <= mode;
                            wr_cnt   <= 2'd0;
                            out_cnt  <= 2'd0;
                            state    <= S1;
                        end
                    end
                end

                S1: begin
                    if (mode_reg == 1'b0) max_reg <= max_comb;
                    else begin
                        zr0 <= z0; zr1 <= z1; zr2 <= z2; zr3 <= z3;
                    end
                    state <= S2;
                end

                S2: begin
                    er0 <= eo0; er1 <= eo1; er2 <= eo2; er3 <= eo3;
                    state <= S3;
                end

                S3: begin
                    if (mode_reg == 1'b0) invsum_reg <= invsum_comb;
                    else begin
                        sr0 <= sc0; sr1 <= sc1; sr2 <= sc2; sr3 <= sc3;
                    end
                    state <= S4;
                end

                S4: begin
                    y_reg   <= {yv3, yv2, yv1, yv0};
                    out_cnt <= 2'd0;
                    state   <= SOUT;
                end

                SOUT: begin
                    y_out <= y_reg[15:0];
                    y_reg <= {16'd0, y_reg[63:16]};
                    if (out_cnt == 2'd3) state <= DN;
                    else out_cnt <= out_cnt + 2'd1;
                end

                DN: begin
                    state <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule