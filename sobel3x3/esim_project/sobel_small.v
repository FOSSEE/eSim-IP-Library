// --- sobel_small.v ---
// sobel_small.v - 3x3 streaming Sobel edge detector, NgVeri-friendly
// Fixed sizes: pixel width 4, line width 4, image height 4, threshold 8
module sobel_small(
    input        clk,
    input        rst,
    input        pixel_valid,
    input  [3:0] pixel_in,
    output reg       out_valid,
    output reg [3:0] mag,
    output reg       edge_out
);

    // ---------------- line buffers ----------------
    reg [3:0] lineA [0:3];
    reg [3:0] lineB [0:3];
    integer i;

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 4; i = i + 1) begin
                lineA[i] <= 4'b0000;
                lineB[i] <= 4'b0000;
            end
        end else if (pixel_valid) begin
            for (i = 3; i > 0; i = i - 1) begin
                lineA[i] <= lineA[i-1];
                lineB[i] <= lineB[i-1];
            end
            lineA[0] <= pixel_in;
            lineB[0] <= lineA[3];
        end
    end

    // ---------------- window and position counters ----------------
    reg [3:0] w00, w01, w02;
    reg [3:0] w10, w11, w12;
    reg [3:0] w20, w21, w22;
    reg [7:0] col, row;
    reg       win_ok;

    // ---------------- Sobel arithmetic ----------------
    wire [5:0] pos_x = {2'b00, w02} + {1'b0, w12, 1'b0} + {2'b00, w22};
    wire [5:0] neg_x = {2'b00, w00} + {1'b0, w10, 1'b0} + {2'b00, w20};
    wire [5:0] pos_y = {2'b00, w20} + {1'b0, w21, 1'b0} + {2'b00, w22};
    wire [5:0] neg_y = {2'b00, w00} + {1'b0, w01, 1'b0} + {2'b00, w02};

    wire [5:0] abs_x = (pos_x >= neg_x) ? (pos_x - neg_x) : (neg_x - pos_x);
    wire [5:0] abs_y = (pos_y >= neg_y) ? (pos_y - neg_y) : (neg_y - pos_y);
    wire [6:0] sum   = {1'b0, abs_x} + {1'b0, abs_y};
    wire       sat   = |sum[6:4];

    always @(posedge clk) begin
        if (rst) begin
            w00 <= 4'b0000; w01 <= 4'b0000; w02 <= 4'b0000;
            w10 <= 4'b0000; w11 <= 4'b0000; w12 <= 4'b0000;
            w20 <= 4'b0000; w21 <= 4'b0000; w22 <= 4'b0000;
            col       <= 8'd0;
            row       <= 8'd0;
            win_ok    <= 1'b0;
            out_valid <= 1'b0;
            mag       <= 4'b0000;
            edge_out  <= 1'b0;
        end else begin
            out_valid <= win_ok;
            if (win_ok) begin
                mag      <= sat ? 4'b1111 : sum[3:0];
                edge_out <= (sum >= 7'd8);
            end
            win_ok <= 1'b0;

            if (pixel_valid) begin
                w20 <= w21;  w21 <= w22;  w22 <= pixel_in;
                w10 <= w11;  w11 <= w12;  w12 <= lineA[3];
                w00 <= w01;  w01 <= w02;  w02 <= lineB[3];

                win_ok <= (row >= 8'd2) && (col >= 8'd2);

                if (col == 8'd3) begin
                    col <= 8'd0;
                    if (row == 8'd3) row <= 8'd0;
                    else             row <= row + 8'd1;
                end else begin
                    col <= col + 8'd1;
                end
            end
        end
    end

endmodule

