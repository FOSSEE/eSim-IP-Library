// --- line_buffer_3x3.v ---
module line_buffer_3x3 #(
    parameter IMG_WIDTH = 8
)(
    input wire clk,
    input wire rst_n,
    input wire pixel_valid,
    input wire [7:0] pixel_in,

    output reg window_valid,

    output wire [7:0] p00,
    output wire [7:0] p01,
    output wire [7:0] p02,

    output wire [7:0] p10,
    output wire [7:0] p11,
    output wire [7:0] p12,

    output wire [7:0] p20,
    output wire [7:0] p21,
    output wire [7:0] p22
);

    reg [7:0] line_buf0 [0:IMG_WIDTH-1];
    reg [7:0] line_buf1 [0:IMG_WIDTH-1];

    reg [7:0] row0 [0:2];
    reg [7:0] row1 [0:2];
    reg [7:0] row2 [0:2];

    reg [15:0] col_count;
    reg [15:0] row_count;

    integer i;

    assign p00 = row0[0];
    assign p01 = row0[1];
    assign p02 = row0[2];

    assign p10 = row1[0];
    assign p11 = row1[1];
    assign p12 = row1[2];

    assign p20 = row2[0];
    assign p21 = row2[1];
    assign p22 = row2[2];

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            col_count <= 0;
            row_count <= 0;
            window_valid <= 0;

            for (i = 0; i < IMG_WIDTH; i = i + 1) begin
                line_buf0[i] <= 0;
                line_buf1[i] <= 0;
            end

            for (i = 0; i < 3; i = i + 1) begin
                row0[i] <= 0;
                row1[i] <= 0;
                row2[i] <= 0;
            end

        end

        else begin

            window_valid <= 0;

            if (pixel_valid) begin

                // Shift horizontal pixel registers

                row0[0] <= row0[1];
                row0[1] <= row0[2];
                row0[2] <= line_buf1[col_count];

                row1[0] <= row1[1];
                row1[1] <= row1[2];
                row1[2] <= line_buf0[col_count];

                row2[0] <= row2[1];
                row2[1] <= row2[2];
                row2[2] <= pixel_in;

                // Update line buffers

                line_buf1[col_count] <= line_buf0[col_count];
                line_buf0[col_count] <= pixel_in;

                // Generate valid window

                if ((row_count >= 2) && (col_count >= 2))
                    window_valid <= 1;

                // Pixel counter

                if (col_count == IMG_WIDTH - 1) begin
                    col_count <= 0;
                    row_count <= row_count + 1;
                end

                else begin
                    col_count <= col_count + 1;
                end

            end
        end
    end

endmodule
