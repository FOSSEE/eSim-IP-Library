`timescale 1ns/1ps
// CRC-16/CCITT-FALSE: poly 0x1021, init 0xFFFF, no reflection, xorout 0.
module crc2919 (
    input wire clk, input wire rst_n, input wire start,
    input wire data_valid, input wire [7:0] data_in,
    input wire check, input wire [15:0] expected_crc,
    output reg [15:0] crc, output reg busy, output reg done, output reg match
);
    integer k;
    reg [15:0] next_crc;
    always @* begin
        next_crc = crc;
        for (k = 7; k >= 0; k = k - 1) begin
            if (next_crc[15] ^ data_in[k])
                next_crc = {next_crc[14:0], 1'b0} ^ 16'h1021;
            else
                next_crc = {next_crc[14:0], 1'b0};
        end
    end
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin crc <= 16'hFFFF; busy <= 0; done <= 0; match <= 0; end
        else begin
            done <= 0;
            if (start) begin crc <= 16'hFFFF; busy <= 1; match <= 0; end
            else if (busy && data_valid) crc <= next_crc;
            else if (busy && check) begin
                done <= 1; match <= (crc == expected_crc); busy <= 0;
            end
        end
    end
endmodule
