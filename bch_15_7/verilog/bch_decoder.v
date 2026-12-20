// -----------------------------------------------------------------------------
// BCH(15,7) decoder top (t = 2): syndrome -> error locator -> corrector.
// Registered outputs (1 clock latency).
//   data_out       : 7 recovered message bits
//   corrected_word : full 15-bit corrected codeword
//   error_detected : at least one error found in the received word
//   uncorrectable  : more than 2 errors (data_out not reliable)
//   num_errors     : 0, 1 or 2 corrected errors
// -----------------------------------------------------------------------------
module bch_decoder (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        rx_valid,
    input  wire [14:0] rx_word,
    output reg  [6:0]  data_out,
    output reg  [14:0] corrected_word,
    output reg         error_detected,
    output reg         uncorrectable,
    output reg  [1:0]  num_errors,
    output reg         dec_valid
);

    wire [7:0]  syndrome;
    wire [14:0] err_pattern;
    wire        err_found;
    wire [1:0]  err_count;
    wire [14:0] corrected;

    bch_syndrome u_syn (
        .rx       (rx_word),
        .syndrome (syndrome)
    );

    bch_error_locator u_loc (
        .syndrome    (syndrome),
        .err_pattern (err_pattern),
        .err_found   (err_found),
        .err_count   (err_count)
    );

    bch_corrector u_cor (
        .rx          (rx_word),
        .err_pattern (err_pattern),
        .err_found   (err_found),
        .corrected   (corrected)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            data_out       <= 7'd0;
            corrected_word <= 15'd0;
            error_detected <= 1'b0;
            uncorrectable  <= 1'b0;
            num_errors     <= 2'd0;
            dec_valid      <= 1'b0;
        end else begin
            dec_valid <= rx_valid;
            if (rx_valid) begin
                corrected_word <= corrected;
                data_out       <= corrected[14:8];
                error_detected <= (syndrome != 8'h00);
                uncorrectable  <= ~err_found;
                num_errors     <= err_count;
            end
        end
    end

endmodule
