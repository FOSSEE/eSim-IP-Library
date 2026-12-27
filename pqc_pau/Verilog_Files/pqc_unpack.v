`timescale 1ns/1ps
`include "pqc_pkg.vh"
// Unpack d-bit coefficients (LSB-first, FIPS-203 ByteDecode_d) from bytes.
module pqc_unpack (
  input  wire        clk,
  input  wire        rst_n,
  input  wire        start,
  input  wire [8:0]  len,       // number of coefficients expected
  input  wire [1:0]  d_sel,
  input  wire [7:0]  byte_data,
  input  wire        byte_valid,
  output wire        byte_ready,
  output wire [11:0] coeff_data,
  output wire        coeff_valid,
  input  wire        coeff_ready,
  output reg         done
);
  reg [3:0] d;
  always @(*) case (d_sel)
    2'd0: d = 4'd4;
    2'd1: d = 4'd10;
    2'd2: d = 4'd11;
    default: d = 4'd10;
  endcase

  reg [23:0] acc;
  reg [5:0]  bv;
  reg [8:0]  cnt;
  reg        running;

  wire [10:0] mask = (11'd1 << d) - 11'd1;

  wire accept_byte = running && byte_valid &&
                     (({2'd0, bv} + 6'd8) <= 6'd24);
  wire emit_coeff  = running && coeff_ready && (bv >= {2'd0, d}) && (cnt < len);

  assign byte_ready  = accept_byte;
  assign coeff_valid = running && (bv >= {2'd0, d}) && (cnt < len);
  assign coeff_data  = {1'b0, acc[10:0] & mask};

  wire [23:0] acc_with_byte  = accept_byte ? (acc | ({16'd0, byte_data} << bv)) : acc;
  wire [23:0] acc_next       = emit_coeff  ? (acc_with_byte >> d)               : acc_with_byte;
  wire [5:0]  bv_plus         = bv + (accept_byte ? 6'd8 : 6'd0);
  wire [5:0]  bv_next         = emit_coeff ? (bv_plus - {2'd0, d}) : bv_plus;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      acc <= 24'd0; bv <= 6'd0; cnt <= 9'd0; running <= 1'b0; done <= 1'b0;
    end else begin
      done <= 1'b0;
      if (start) begin
        acc <= 24'd0; bv <= 6'd0; cnt <= 9'd0; running <= 1'b1;
      end else if (running) begin
        acc <= acc_next;
        bv  <= bv_next;
        cnt <= cnt + (emit_coeff ? 9'd1 : 9'd0);
        if (!accept_byte && !emit_coeff && (cnt >= len) && (bv == 6'd0)) begin
          running <= 1'b0;
          done    <= 1'b1;
        end
      end
    end
  end
endmodule