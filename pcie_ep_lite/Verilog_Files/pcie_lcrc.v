//============================================================================
// pcie_lcrc.v — CRC-32 (Link CRC) generator
//
// Standard CRC-32 (Ethernet/ZIP polynomial 0x04C11DB7, reflected 0xEDB88320)
//   - initial value  : 0xFFFFFFFF
//   - final XOR       : 0xFFFFFFFF
//   - per-byte byte order: LSB-first within each 32-bit word
//
// Streaming interface:
//   init       - pulse before each packet; resets CRC to 0xFFFFFFFF
//   data_valid - pulse for each 32-bit word of the packet (header + payload)
//   finalize   - pulse after the last word; lcrc_out becomes ~crc
//
// lcrc_out is combinational when finalize=1, so the consumer can read it
// in the same cycle. Otherwise it holds the last latched value.
//============================================================================
module pcie_lcrc (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        init,
    input  wire        data_valid,
    input  wire [31:0] data_in,
    input  wire        finalize,
    output wire [31:0] lcrc_out
);

    // Compute CRC over one byte (reflected algorithm)
    function [31:0] crc32_byte;
        input [31:0] c_in;
        input [7:0]  b_in;
        integer i;
        reg [31:0] c;
        begin
            c = c_in ^ {24'h0, b_in};
            for (i = 0; i < 8; i = i + 1) begin
                if (c[0]) c = (c >> 1) ^ 32'hEDB88320;
                else      c = c >> 1;
            end
            crc32_byte = c;
        end
    endfunction

    reg [31:0] crc;
    reg [31:0] lcrc_reg;

    // If init pulses the same cycle as data_valid, start from 0xFFFFFFFF
    wire [31:0] crc_start = init ? 32'hFFFF_FFFF : crc;

    // Cascade four bytes of the current DW, LSB first
    wire [31:0] c0 = crc32_byte(crc_start, data_in[ 7: 0]);
    wire [31:0] c1 = crc32_byte(c0,        data_in[15: 8]);
    wire [31:0] c2 = crc32_byte(c1,        data_in[23:16]);
    wire [31:0] c3 = crc32_byte(c2,        data_in[31:24]);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            crc      <= 32'hFFFF_FFFF;
            lcrc_reg <= 32'h0000_0000;
        end else if (data_valid) begin
            crc <= c3;
            if (finalize) lcrc_reg <= ~c3;
        end else if (init) begin
            crc      <= 32'hFFFF_FFFF;
            lcrc_reg <= 32'h0000_0000;
        end else if (finalize) begin
            lcrc_reg <= ~crc;
        end
    end

    wire [31:0] crc_for_out = data_valid ? c3 : crc;
    assign lcrc_out = finalize ? ~crc_for_out : lcrc_reg;

endmodule