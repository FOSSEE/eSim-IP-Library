/* verilator lint_off UNUSED*/ /* verilator lint_off DECLFILENAME*/ /* verilator lint_off WIDTH*/
// -----------------------------------------------------------------------------
// sobel_small_demo.v - top level for eSim / NgVeri: stimulus + Sobel detector
//
// Add this file as the top level in the NgVeri tab, and add sobel_small.v and
// sobel_small_stim.v as dependency files.
//
//   inputs : clk, rst, img_sel[1:0]                          (4 pins)
//   outputs: pixel_valid_o, pixel_o[3:0]   the pixel stream being fed in
//            out_valid, mag[3:0], edge_out the Sobel results (11 pins total)
// -----------------------------------------------------------------------------
module sobel_small_demo (
    input  wire       clk,
    input  wire       rst,
    input  wire [1:0] img_sel,
    output wire       pixel_valid_o,
    output wire [3:0] pixel_o,
    output wire       out_valid,
    output wire [3:0] mag,
    output wire       edge_out
);

    wire       pv;
    wire [3:0] pix;

    sobel_stim #(.PW(4), .IDLE(8)) u_stim (
        .clk(clk), .rst(rst), .img_sel(img_sel),
        .pixel_valid(pv), .pixel_in(pix)
    );

    sobel_small #(.PW(4), .LINE_W(4), .IMG_H(4), .THRESH(8)) u_sobel (
        .clk(clk), .rst(rst),
        .pixel_valid(pv), .pixel_in(pix),
        .out_valid(out_valid), .mag(mag), .edge_out(edge_out)
    );

    assign pixel_valid_o = pv;
    assign pixel_o       = pix;

endmodule
