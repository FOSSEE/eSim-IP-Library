`default_nettype none

// mode: 0 = encode, 1 = decode
module ldpc_codec_esim (
    input  wire        clk,
    input  wire        rst,
    input  wire        mode,
    input  wire        start,
    input  wire [7:0]  data_in,
    input  wire        data_valid,
    output wire [7:0]  data_out,
    output wire        data_out_valid,
    output wire        done
);
    wire [7:0] enc_out, dec_out;
    wire       enc_v,   dec_v;
    wire       enc_done, dec_done;

    // Only the selected engine sees start/data_valid. Otherwise the idle
    // engine gets started too and can get stuck waiting for input, which
    // makes it ignore the next real start.
    wire start_enc = start      & ~mode;
    wire start_dec = start      &  mode;
    wire valid_enc = data_valid & ~mode;
    wire valid_dec = data_valid &  mode;

    ldpc_sraa_encoder u_enc (
        .clk        (clk),
        .rst        (rst),
        .start      (start_enc),
        .msg_in     (data_in),
        .msg_valid  (valid_enc),
        .code_out   (enc_out),
        .code_valid (enc_v),
        .done       (enc_done)
    );

    ldpc_decoder_simple u_dec (
        .clk            (clk),
        .rst            (rst),
        .start          (start_dec),
        .data_in        (data_in),
        .data_valid     (valid_dec),
        .data_out       (dec_out),
        .data_out_valid (dec_v),
        .done           (dec_done)
    );

    assign data_out       = mode ? dec_out : enc_out;
    assign data_out_valid = mode ? dec_v   : enc_v;
    assign done           = mode ? dec_done: enc_done;

endmodule

`default_nettype wire