// =============================================================================
// Ternary Content Addressable Memory (TCAM) Controller
// eSim / NgVeri Compatible Version
// =============================================================================
// Fixed for eSim NgVeri:
//   - No parameter arithmetic in port/wire widths (all literal numbers)
//   - No generate/genvar blocks (match logic fully unrolled)
//   - No replication constants like {N{1'b0}} (replaced with literals)
//   - No parameter passing on instantiation
//   - Integer for-loops replaced with explicit unrolled reset
//
// Configuration (hardcoded):
//   DEPTH = 16 entries
//   WIDTH = 8  bits per entry
//   ADDR_W= 4  bits (address)
//
// Interface:
//   Clk       - Rising-edge clock
//   Rst_n     - Active-low synchronous reset
//   WrEn      - 1 = write mode, 0 = search mode
//   WrAddr    - [3:0]  entry to write (0-15)
//   WrData    - [7:0]  data pattern
//   WrMask    - [7:0]  don't-care mask (1 = X, 0 = must match)
//   SearchKey - [7:0]  key to look up
//   Hit       - 1 if any entry matches
//   HitAddr   - [3:0]  lowest-index matching entry
//   HitVec    - [15:0] per-entry match bits
// =============================================================================

`timescale 1ns / 1ps

module tcam_controller (
    input  wire        Clk,
    input  wire        Rst_n,

    // Write port
    input  wire        WrEn,
    input  wire [3:0]  WrAddr,
    input  wire [7:0]  WrData,
    input  wire [7:0]  WrMask,

    // Search port
    input  wire [7:0]  SearchKey,

    // Outputs
    output reg         Hit,
    output reg  [3:0]  HitAddr,
    output reg  [15:0] HitVec
);

    // =========================================================================
    // Internal storage (16 entries x 8 bits)
    // =========================================================================
    reg [7:0] tcam_data  [0:15];
    reg [7:0] tcam_mask  [0:15];
    reg       tcam_valid [0:15];

    // =========================================================================
    // Combinational ternary match — all 16 entries in parallel
    //   match[i] = valid[i] AND ((SearchKey XOR data[i]) AND NOT mask[i]) == 0
    // =========================================================================
    wire [15:0] match_vec;
    wire        any_hit;

    assign match_vec[0]  = tcam_valid[0]  && (((SearchKey ^ tcam_data[0])  & ~tcam_mask[0])  == 8'h00);
    assign match_vec[1]  = tcam_valid[1]  && (((SearchKey ^ tcam_data[1])  & ~tcam_mask[1])  == 8'h00);
    assign match_vec[2]  = tcam_valid[2]  && (((SearchKey ^ tcam_data[2])  & ~tcam_mask[2])  == 8'h00);
    assign match_vec[3]  = tcam_valid[3]  && (((SearchKey ^ tcam_data[3])  & ~tcam_mask[3])  == 8'h00);
    assign match_vec[4]  = tcam_valid[4]  && (((SearchKey ^ tcam_data[4])  & ~tcam_mask[4])  == 8'h00);
    assign match_vec[5]  = tcam_valid[5]  && (((SearchKey ^ tcam_data[5])  & ~tcam_mask[5])  == 8'h00);
    assign match_vec[6]  = tcam_valid[6]  && (((SearchKey ^ tcam_data[6])  & ~tcam_mask[6])  == 8'h00);
    assign match_vec[7]  = tcam_valid[7]  && (((SearchKey ^ tcam_data[7])  & ~tcam_mask[7])  == 8'h00);
    assign match_vec[8]  = tcam_valid[8]  && (((SearchKey ^ tcam_data[8])  & ~tcam_mask[8])  == 8'h00);
    assign match_vec[9]  = tcam_valid[9]  && (((SearchKey ^ tcam_data[9])  & ~tcam_mask[9])  == 8'h00);
    assign match_vec[10] = tcam_valid[10] && (((SearchKey ^ tcam_data[10]) & ~tcam_mask[10]) == 8'h00);
    assign match_vec[11] = tcam_valid[11] && (((SearchKey ^ tcam_data[11]) & ~tcam_mask[11]) == 8'h00);
    assign match_vec[12] = tcam_valid[12] && (((SearchKey ^ tcam_data[12]) & ~tcam_mask[12]) == 8'h00);
    assign match_vec[13] = tcam_valid[13] && (((SearchKey ^ tcam_data[13]) & ~tcam_mask[13]) == 8'h00);
    assign match_vec[14] = tcam_valid[14] && (((SearchKey ^ tcam_data[14]) & ~tcam_mask[14]) == 8'h00);
    assign match_vec[15] = tcam_valid[15] && (((SearchKey ^ tcam_data[15]) & ~tcam_mask[15]) == 8'h00);

    assign any_hit = |match_vec;

    // =========================================================================
    // Priority encoder — lowest index wins (fully unrolled, no for-loop)
    // =========================================================================
    reg [3:0] pri_addr;

    always @(*) begin
        // Start from highest index; last overwrite gives lowest index
        if      (match_vec[0])  pri_addr = 4'd0;
        else if (match_vec[1])  pri_addr = 4'd1;
        else if (match_vec[2])  pri_addr = 4'd2;
        else if (match_vec[3])  pri_addr = 4'd3;
        else if (match_vec[4])  pri_addr = 4'd4;
        else if (match_vec[5])  pri_addr = 4'd5;
        else if (match_vec[6])  pri_addr = 4'd6;
        else if (match_vec[7])  pri_addr = 4'd7;
        else if (match_vec[8])  pri_addr = 4'd8;
        else if (match_vec[9])  pri_addr = 4'd9;
        else if (match_vec[10]) pri_addr = 4'd10;
        else if (match_vec[11]) pri_addr = 4'd11;
        else if (match_vec[12]) pri_addr = 4'd12;
        else if (match_vec[13]) pri_addr = 4'd13;
        else if (match_vec[14]) pri_addr = 4'd14;
        else if (match_vec[15]) pri_addr = 4'd15;
        else                    pri_addr = 4'd0;
    end

    // =========================================================================
    // Write logic (synchronous) + Reset — fully unrolled (no for-loop)
    // =========================================================================
    always @(posedge Clk) begin
        if (!Rst_n) begin
            // Reset all 16 entries explicitly
            tcam_data[0]  <= 8'h00; tcam_mask[0]  <= 8'h00; tcam_valid[0]  <= 1'b0;
            tcam_data[1]  <= 8'h00; tcam_mask[1]  <= 8'h00; tcam_valid[1]  <= 1'b0;
            tcam_data[2]  <= 8'h00; tcam_mask[2]  <= 8'h00; tcam_valid[2]  <= 1'b0;
            tcam_data[3]  <= 8'h00; tcam_mask[3]  <= 8'h00; tcam_valid[3]  <= 1'b0;
            tcam_data[4]  <= 8'h00; tcam_mask[4]  <= 8'h00; tcam_valid[4]  <= 1'b0;
            tcam_data[5]  <= 8'h00; tcam_mask[5]  <= 8'h00; tcam_valid[5]  <= 1'b0;
            tcam_data[6]  <= 8'h00; tcam_mask[6]  <= 8'h00; tcam_valid[6]  <= 1'b0;
            tcam_data[7]  <= 8'h00; tcam_mask[7]  <= 8'h00; tcam_valid[7]  <= 1'b0;
            tcam_data[8]  <= 8'h00; tcam_mask[8]  <= 8'h00; tcam_valid[8]  <= 1'b0;
            tcam_data[9]  <= 8'h00; tcam_mask[9]  <= 8'h00; tcam_valid[9]  <= 1'b0;
            tcam_data[10] <= 8'h00; tcam_mask[10] <= 8'h00; tcam_valid[10] <= 1'b0;
            tcam_data[11] <= 8'h00; tcam_mask[11] <= 8'h00; tcam_valid[11] <= 1'b0;
            tcam_data[12] <= 8'h00; tcam_mask[12] <= 8'h00; tcam_valid[12] <= 1'b0;
            tcam_data[13] <= 8'h00; tcam_mask[13] <= 8'h00; tcam_valid[13] <= 1'b0;
            tcam_data[14] <= 8'h00; tcam_mask[14] <= 8'h00; tcam_valid[14] <= 1'b0;
            tcam_data[15] <= 8'h00; tcam_mask[15] <= 8'h00; tcam_valid[15] <= 1'b0;
        end else if (WrEn) begin
            tcam_data [WrAddr] <= WrData;
            tcam_mask [WrAddr] <= WrMask;
            tcam_valid[WrAddr] <= 1'b1;
        end
    end

    // =========================================================================
    // Output registers (1 clock pipeline)
    // =========================================================================
    always @(posedge Clk) begin
        if (!Rst_n) begin
            Hit     <= 1'b0;
            HitAddr <= 4'h0;
            HitVec  <= 16'h0000;
        end else if (!WrEn) begin
            Hit     <= any_hit;
            HitAddr <= pri_addr;
            HitVec  <= match_vec;
        end
    end

endmodule
