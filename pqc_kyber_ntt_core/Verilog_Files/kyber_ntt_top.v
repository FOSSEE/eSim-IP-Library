`timescale 1ns/1ps
`include "kyber_ntt_pkg.vh"

module kyber_ntt_top (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [1:0]  mode,
    input  wire [11:0] din,
    input  wire        din_valid,
    output wire        din_ready,
    output wire [11:0] dout,
    output wire        dout_valid,
    input  wire        dout_ready,
    output wire        done
);

    localparam S_IDLE=4'd0, S_LOADA=4'd1, S_LOADB=4'd2, S_NTT=4'd3,
               S_PWM=4'd4, S_SCALE=4'd5, S_STORE=4'd6, S_DONE=4'd7;

    reg [3:0]  state;
    reg [9:0]  cnt;
    reg [1:0]  mode_q;
    reg [11:0] mem_a [0:255];
    reg [11:0] mem_b [0:255];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)                          mode_q <= 2'd0;
        else if (state == S_IDLE && start)   mode_q <= mode;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE; cnt <= 10'd0;
        end else begin
            case (state)
                S_IDLE:  if (start) begin state <= S_LOADA; cnt <= 0; end
                S_LOADA: if (din_valid) begin
                    if (cnt == 255) begin
                        state <= (mode_q == 2'd2) ? S_LOADB : S_NTT;
                        cnt   <= 0;
                    end else cnt <= cnt + 1;
                end
                S_LOADB: if (din_valid) begin
                    if (cnt == 255) begin state <= S_PWM; cnt <= 0; end
                    else            cnt <= cnt + 1;
                end
                S_NTT:   if (cnt == 895) begin
                    state <= (mode_q == 2'd1) ? S_SCALE : S_STORE;
                    cnt   <= 0;
                end else cnt <= cnt + 1;
                S_PWM:   if (cnt == 255) begin state <= S_STORE; cnt <= 0; end
                         else            cnt <= cnt + 1;
                S_SCALE: if (cnt == 255) begin state <= S_STORE; cnt <= 0; end
                         else            cnt <= cnt + 1;
                S_STORE: if (dout_ready) begin
                    if (cnt == 255) begin state <= S_DONE; cnt <= 0; end
                    else            cnt <= cnt + 1;
                end
                S_DONE:  state <= S_IDLE;
                default: state <= S_IDLE;
            endcase
        end
    end

    assign din_ready  = (state == S_LOADA) | (state == S_LOADB);
    assign dout_valid = (state == S_STORE);
    assign done       = (state == S_DONE);
    assign dout       = mem_a[cnt[7:0]];

    wire [2:0]  stage    = cnt[9:7];
    wire [6:0]  bidx     = cnt[6:0];
    wire [7:0]  len      = mode_q ? (8'd2    << stage) : (8'd128 >> stage);
    wire [7:0]  shift    = mode_q ? (stage + 8'd1)     : (8'd7 - stage);
    wire [7:0]  si       = bidx >> shift;
    wire [15:0] len2     = {8'b0, len} << 1;
    wire [15:0] start_addr = {8'b0, si} * len2;
    wire [7:0]  ji       = bidx - (si * len);
    wire [7:0]  j        = start_addr[7:0] + ji;
    wire [7:0]  j_len    = j + len;

    wire [7:0]  k = mode_q ? (((8'd128 >> stage) - 8'd1) - si)
                       : ((8'd1 << stage)             + si);
    wire [11:0] zeta_val;
    kyber_twiddle_rom u_rom (.addr(k[6:0]), .dout(zeta_val));

    wire [11:0] a_val = mem_a[j];
    wire [11:0] b_val = mem_a[j_len];
    wire [11:0] a_new, b_new;

    kyber_butterfly u_bf (
        .a(a_val), .b(b_val), .zeta(zeta_val), .inv(mode_q[0]),
        .a_out(a_new), .b_out(b_new)
    );

    wire [11:0] pwm_res   = barrett_mul(mem_a[cnt[7:0]], mem_b[cnt[7:0]]);
    wire [11:0] scale_res = mont_mul(mem_a[cnt[7:0]], 12'd1441);

    always @(posedge clk) begin
        if (state == S_LOADA && din_valid) mem_a[cnt[7:0]] <= din;
        if (state == S_LOADB && din_valid) mem_b[cnt[7:0]] <= din;
        if (state == S_NTT) begin
            mem_a[j]     <= a_new;
            mem_a[j_len] <= b_new;
        end
        if (state == S_PWM)   mem_a[cnt[7:0]] <= pwm_res;
        if (state == S_SCALE) mem_a[cnt[7:0]] <= scale_res;
    end

endmodule