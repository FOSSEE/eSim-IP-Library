module rgb2ycbcr (
    input wire clk,
    input wire rst,
    input wire [7:0] R,
    input wire [7:0] G,
    input wire [7:0] B,
    output reg [7:0] Y,
    output reg [7:0] Cb,
    output reg [7:0] Cr
);

    wire [15:0] y_tmp;
    wire [15:0] cb_tmp;
    wire [15:0] cr_tmp;

    // Fixed point arithmetic scaling by 256 (shift right by 8)
    // Y  = 0.299R + 0.587G + 0.114B
    // Cb = -0.169R - 0.331G + 0.500B + 128
    // Cr = 0.500R - 0.419G - 0.081B + 128
    
    // We multiply coefficients by 256
    assign y_tmp  = (16'd77 * R) + (16'd150 * G) + (16'd29 * B);
    assign cb_tmp = (16'd128 * B) + 16'd32768 - (16'd43 * R) - (16'd85 * G);
    assign cr_tmp = (16'd128 * R) + 16'd32768 - (16'd107 * G) - (16'd21 * B);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            Y  <= 8'd0;
            Cb <= 8'd0;
            Cr <= 8'd0;
        end else begin
            Y  <= y_tmp[15:8];
            Cb <= cb_tmp[15:8];
            Cr <= cr_tmp[15:8];
        end
    end

endmodule
