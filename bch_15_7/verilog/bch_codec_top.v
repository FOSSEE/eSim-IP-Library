// -----------------------------------------------------------------------------
// BCH(15,7) codec top: encoder -> (channel error injection port) -> decoder.
// 'error_mask' is XORed onto the codeword to emulate channel errors, so the
// whole IP can be demonstrated on a single eSim schematic block.
// Set error_mask = 15'd0 for an ideal channel.
// -----------------------------------------------------------------------------
module bch_codec_top (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        data_valid,
    input  wire [6:0]  data_in,
    input  wire [14:0] error_mask,
    output wire [14:0] codeword,
    output wire [6:0]  data_out,
    output wire        error_detected,
    output wire        uncorrectable,
    output wire [1:0]  num_errors,
    output wire        dec_valid
);

    wire        cw_valid;
    wire [14:0] cw;
    wire [14:0] corrected_word;

    assign codeword = cw;

    bch_encoder u_enc (
        .clk        (clk),
        .rst_n      (rst_n),
        .data_valid (data_valid),
        .data_in    (data_in),
        .codeword   (cw),
        .cw_valid   (cw_valid)
    );

    bch_decoder u_dec (
        .clk            (clk),
        .rst_n          (rst_n),
        .rx_valid       (cw_valid),
        .rx_word        (cw ^ error_mask),
        .data_out       (data_out),
        .corrected_word (corrected_word),
        .error_detected (error_detected),
        .uncorrectable  (uncorrectable),
        .num_errors     (num_errors),
        .dec_valid      (dec_valid)
    );

endmodule
