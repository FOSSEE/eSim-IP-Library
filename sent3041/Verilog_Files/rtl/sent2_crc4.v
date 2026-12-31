`timescale 1ns/1ps

// SENT recommended CRC-4:
// Polynomial: x^4 + x^3 + x^2 + 1 (0xD)
// Initial seed: 0x5
// Six data nibbles are processed MS-nibble first.
// A final zero nibble is appended (recommended 2010+ method).
module sent2_crc4 (
    input  wire [23:0] data_in,
    output wire [3:0]  crc_out
);

    function [3:0] crc_step;
        input [3:0] crc_in;
        input [3:0] nibble;
        reg   [3:0] c;
        integer i;
        begin
            c = crc_in ^ nibble;
            for (i = 0; i < 4; i = i + 1) begin
                if (c[3])
                    c = {c[2:0], 1'b0} ^ 4'hD;
                else
                    c = {c[2:0], 1'b0};
            end
            crc_step = c;
        end
    endfunction

    reg [3:0] crc;
    always @* begin
        crc = 4'h5;
        crc = crc_step(crc, data_in[23:20]);
        crc = crc_step(crc, data_in[19:16]);
        crc = crc_step(crc, data_in[15:12]);
        crc = crc_step(crc, data_in[11:8]);
        crc = crc_step(crc, data_in[7:4]);
        crc = crc_step(crc, data_in[3:0]);
        crc = crc_step(crc, 4'h0);
    end

    assign crc_out = crc;

endmodule
