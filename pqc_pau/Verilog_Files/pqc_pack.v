`timescale 1ns/1ps
`include "pqc_pkg.vh"

// Pack d-bit coefficients (LSB-first, FIPS-203 ByteEncode_d) into bytes.
module pqc_pack (
  input  wire        clk,
  input  wire        rst_n,
  input  wire        start,
  input  wire [8:0]  len,       // number of coefficients (<= 256)
  input  wire [1:0]  d_sel,
  input  wire [10:0] coeff_data,
  input  wire        coeff_valid,
  output wire        coeff_ready,
  output wire [7:0]  byte_data,
  output wire        byte_valid,
  input  wire        byte_ready,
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
  reg [5:0]  bv;      // valid bits in acc
  reg [8:0]  cnt;     // coefficients accepted
  reg        running;

  // Combinational views
  wire accept_coeff = running && coeff_valid && (cnt < len) &&
                      (({2'd0, bv} + {2'd0, d}) <= 6'd24);
  wire emit_byte    = running && byte_ready && (bv >= 6'd8);

  assign coeff_ready = accept_coeff;
  assign byte_valid  = running && (bv >= 6'd8);
  assign byte_data   = acc[7:0];

  wire [23:0] acc_with_coeff  = accept_coeff ? (acc | ({13'd0, coeff_data} << bv)) : acc;
  wire [23:0] acc_next        = emit_byte    ? (acc_with_coeff >> 8)              : acc_with_coeff;
  wire [5:0]  bv_plus          = bv + (accept_coeff ? d : 6'd0);
  wire [5:0]  bv_next          = emit_byte ? (bv_plus - 6'd8) : bv_plus;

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
        cnt <= cnt + (accept_coeff ? 9'd1 : 9'd0);
        if (!accept_coeff && !emit_byte && (cnt >= len) && (bv == 6'd0)) begin
          running <= 1'b0;
          done    <= 1'b1;
        end
      end
    end
  end
endmodule