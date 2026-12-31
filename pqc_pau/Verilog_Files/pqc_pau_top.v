`timescale 1ns/1ps
`include "pqc_pkg.vh"

module pqc_pau_top #(
  parameter integer Q    = `PQC_Q,
  parameter integer QINV = `PQC_QINV
)(
  input  wire        clk,
  input  wire        rst_n,

  input  wire [2:0]  cfg_op,
  input  wire [1:0]  cfg_d,
  input  wire [8:0]  cfg_len,
  input  wire        cfg_start,
  output reg         cfg_done,

  input  wire [11:0] s_axis_a_tdata,
  input  wire        s_axis_a_tvalid,
  output wire        s_axis_a_tready,

  input  wire [11:0] s_axis_b_tdata,
  input  wire        s_axis_b_tvalid,
  output wire        s_axis_b_tready,

  output wire [11:0] m_axis_coef_tdata,
  output wire        m_axis_coef_tvalid,
  input  wire        m_axis_coef_tready,

  input  wire [7:0]  s_axis_byte_tdata,
  input  wire        s_axis_byte_tvalid,
  output wire        s_axis_byte_tready,

  output wire [7:0]  m_axis_byte_tdata,
  output wire        m_axis_byte_tvalid,
  input  wire        m_axis_byte_tready,

  output reg         err_overflow
);

  // ----- mode flags -----
  wire arith_mode = (cfg_op == `PQC_OP_PWM) ||
                    (cfg_op == `PQC_OP_ADD) ||
                    (cfg_op == `PQC_OP_SUB);

  // ----- compress path -----
  wire [10:0] comp_y;
  pqc_compress u_comp (.x_in(s_axis_a_tdata), .d_sel(cfg_d), .y_out(comp_y));

  wire        pack_done, pack_coeff_ready, pack_byte_valid;
  wire [7:0]  pack_byte_data;
  pqc_pack u_pack (
    .clk(clk), .rst_n(rst_n),
    .start (cfg_start && (cfg_op == `PQC_OP_COMP)),
    .len   (cfg_len), .d_sel(cfg_d),
    .coeff_data (comp_y),
    .coeff_valid(s_axis_a_tvalid),
    .coeff_ready(pack_coeff_ready),
    .byte_data (pack_byte_data),
    .byte_valid(pack_byte_valid),
    .byte_ready(m_axis_byte_tready),
    .done      (pack_done)
  );

  // ----- unpack / decompress path -----
  wire        unpack_done, unpack_byte_ready, unpack_coeff_valid;
  wire [11:0] unpack_coeff_data;
  pqc_unpack u_unpack (
    .clk(clk), .rst_n(rst_n),
    .start (cfg_start && (cfg_op == `PQC_OP_DECOMP)),
    .len   (cfg_len), .d_sel(cfg_d),
    .byte_data (s_axis_byte_tdata),
    .byte_valid(s_axis_byte_tvalid),
    .byte_ready(unpack_byte_ready),
    .coeff_data(unpack_coeff_data),
    .coeff_valid(unpack_coeff_valid),
    .coeff_ready(m_axis_coef_tready),
    .done      (unpack_done)
  );

  wire [11:0] decomp_x;
  pqc_decompress u_decomp (
    .y_in (unpack_coeff_data[10:0]),   // FIX: was s_axis_byte_tdata
    .d_sel(cfg_d),
    .x_out(decomp_x)
  );

  // ----- arithmetic -----
  wire [11:0] pwm_r, add_r, sub_r, arith_r;
  pqc_pwm    u_pwm (.a(s_axis_a_tdata), .b(s_axis_b_tdata), .r(pwm_r));
  pqc_addsub u_add (.mode(1'b0), .a(s_axis_a_tdata), .b(s_axis_b_tdata), .r(add_r));
  pqc_addsub u_sub (.mode(1'b1), .a(s_axis_a_tdata), .b(s_axis_b_tdata), .r(sub_r));

  assign arith_r = (cfg_op == `PQC_OP_PWM) ? pwm_r :
                   (cfg_op == `PQC_OP_ADD) ? add_r :
                   (cfg_op == `PQC_OP_SUB) ? sub_r : 12'd0;

  wire arith_valid = arith_mode && s_axis_a_tvalid && s_axis_b_tvalid;

  // ----- AXI-Stream handshakes -----
  assign s_axis_a_tready = arith_mode ? 1'b1 :
                           (cfg_op == `PQC_OP_COMP) ? pack_coeff_ready : 1'b0;
  assign s_axis_b_tready = arith_mode ? 1'b1 : 1'b0;
  assign s_axis_byte_tready = (cfg_op == `PQC_OP_DECOMP) ? unpack_byte_ready : 1'b0;

  assign m_axis_coef_tdata  = (cfg_op == `PQC_OP_DECOMP) ? decomp_x   : arith_r;
  assign m_axis_coef_tvalid = (cfg_op == `PQC_OP_DECOMP) ? unpack_coeff_valid
                                                          : arith_valid;
  assign m_axis_byte_tdata  = pack_byte_data;
  assign m_axis_byte_tvalid = (cfg_op == `PQC_OP_COMP) ? pack_byte_valid : 1'b0;

  // ----- status -----
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      cfg_done     <= 1'b0;
      err_overflow <= 1'b0;
    end else begin
      cfg_done <= (cfg_op == `PQC_OP_COMP)   ? pack_done   :
                  (cfg_op == `PQC_OP_DECOMP) ? unpack_done : 1'b0;
      if (arith_mode || (cfg_op == `PQC_OP_COMP)) begin
        if (s_axis_a_tvalid && (s_axis_a_tdata >= Q)) err_overflow <= 1'b1;
      end
    end
  end
endmodule