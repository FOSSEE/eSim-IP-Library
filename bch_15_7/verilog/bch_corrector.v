// -----------------------------------------------------------------------------
// Corrector: XOR the error pattern with the received word.
// If the error is uncorrectable, the word is passed through unchanged.
// -----------------------------------------------------------------------------
module bch_corrector (
    input  wire [14:0] rx,
    input  wire [14:0] err_pattern,
    input  wire        err_found,
    output wire [14:0] corrected
);

    assign corrected = err_found ? (rx ^ err_pattern) : rx;

endmodule
