/* verilator lint_off UNUSED*/ /* verilator lint_off DECLFILENAME*/ /* verilator lint_off WIDTH*/ /* verilator lint_off CASEINCOMPLETE*/
// -----------------------------------------------------------------------------
// sobel_small_stim.v - built-in pixel stimulus for sobel_small (eSim / NgVeri)
//
// Replaces the 4 pixel_in pins and pixel_valid by an internal generator, so the
// schematic only needs clk, rst and img_sel to drive the design.
//
// After reset it sends one 4x4 frame (16 pixels, pixel_valid = 1), then stays
// idle for IDLE clocks, and repeats. The idle time lets the last results come
// out before the next frame starts.
//
// img_sel : 0 = mixed gradients  (results 6, 10, 12, 4 / edge 0,1,1,0)
//           1 = strong vertical step 0/15 (all results 15, edge 1)
//           2 = weak vertical step 0/1    (all results 4,  edge 0)
//           3 = flat image                (all results 0,  edge 0)
// Change img_sel only while rst is high or during the idle time.
// Values are the same as in esim_stimuli.txt.
// -----------------------------------------------------------------------------
module sobel_stim #(
    parameter PW   = 4,
    parameter IDLE = 8          // idle clocks between frames
)(
    input  wire          clk,
    input  wire          rst,
    input  wire [1:0]    img_sel,
    output reg           pixel_valid,
    output reg  [PW-1:0] pixel_in
);

    reg [7:0]    cnt;           // 0 .. 15+IDLE
    reg [PW-1:0] rom_val;

    // ---------------- image ROM ----------------
    always @(*) begin
        rom_val = 4'd0;
        case (img_sel)
            2'd0: begin   // image A: mixed gradients (results 6,10,12,4)
                case (cnt[3:0])
                    4'd0: rom_val = 4'd5;
                    4'd1: rom_val = 4'd2;
                    4'd2: rom_val = 4'd9;
                    4'd3: rom_val = 4'd0;
                    4'd4: rom_val = 4'd7;
                    4'd5: rom_val = 4'd8;
                    4'd6: rom_val = 4'd4;
                    4'd7: rom_val = 4'd5;
                    4'd8: rom_val = 4'd4;
                    4'd9: rom_val = 4'd7;
                    4'd10: rom_val = 4'd4;
                    4'd11: rom_val = 4'd8;
                    4'd12: rom_val = 4'd5;
                    4'd13: rom_val = 4'd5;
                    4'd14: rom_val = 4'd4;
                    4'd15: rom_val = 4'd5;
                    default: rom_val = 4'd0;
                endcase
            end
            2'd1: begin   // image B: strong vertical step (saturates)
                case (cnt[3:0])
                    4'd0: rom_val = 4'd0;
                    4'd1: rom_val = 4'd0;
                    4'd2: rom_val = 4'd15;
                    4'd3: rom_val = 4'd15;
                    4'd4: rom_val = 4'd0;
                    4'd5: rom_val = 4'd0;
                    4'd6: rom_val = 4'd15;
                    4'd7: rom_val = 4'd15;
                    4'd8: rom_val = 4'd0;
                    4'd9: rom_val = 4'd0;
                    4'd10: rom_val = 4'd15;
                    4'd11: rom_val = 4'd15;
                    4'd12: rom_val = 4'd0;
                    4'd13: rom_val = 4'd0;
                    4'd14: rom_val = 4'd15;
                    4'd15: rom_val = 4'd15;
                    default: rom_val = 4'd0;
                endcase
            end
            2'd2: begin   // image C: weak vertical step (below threshold)
                case (cnt[3:0])
                    4'd0: rom_val = 4'd0;
                    4'd1: rom_val = 4'd0;
                    4'd2: rom_val = 4'd1;
                    4'd3: rom_val = 4'd1;
                    4'd4: rom_val = 4'd0;
                    4'd5: rom_val = 4'd0;
                    4'd6: rom_val = 4'd1;
                    4'd7: rom_val = 4'd1;
                    4'd8: rom_val = 4'd0;
                    4'd9: rom_val = 4'd0;
                    4'd10: rom_val = 4'd1;
                    4'd11: rom_val = 4'd1;
                    4'd12: rom_val = 4'd0;
                    4'd13: rom_val = 4'd0;
                    4'd14: rom_val = 4'd1;
                    4'd15: rom_val = 4'd1;
                    default: rom_val = 4'd0;
                endcase
            end
            2'd3: begin   // image D: flat image (no edges)
                case (cnt[3:0])
                    4'd0: rom_val = 4'd7;
                    4'd1: rom_val = 4'd7;
                    4'd2: rom_val = 4'd7;
                    4'd3: rom_val = 4'd7;
                    4'd4: rom_val = 4'd7;
                    4'd5: rom_val = 4'd7;
                    4'd6: rom_val = 4'd7;
                    4'd7: rom_val = 4'd7;
                    4'd8: rom_val = 4'd7;
                    4'd9: rom_val = 4'd7;
                    4'd10: rom_val = 4'd7;
                    4'd11: rom_val = 4'd7;
                    4'd12: rom_val = 4'd7;
                    4'd13: rom_val = 4'd7;
                    4'd14: rom_val = 4'd7;
                    4'd15: rom_val = 4'd7;
                    default: rom_val = 4'd0;
                endcase
            end
            default: rom_val = 4'd0;
        endcase
    end

    // ---------------- sequencer ----------------
    always @(posedge clk) begin
        if (rst) begin
            cnt         <= 8'd0;
            pixel_valid <= 1'b0;
            pixel_in    <= {PW{1'b0}};
        end else begin
            pixel_valid <= (cnt < 8'd16);
            pixel_in    <= (cnt < 8'd16) ? rom_val : {PW{1'b0}};
            if (cnt == 8'd15 + IDLE) cnt <= 8'd0;
            else                     cnt <= cnt + 8'd1;
        end
    end

endmodule
