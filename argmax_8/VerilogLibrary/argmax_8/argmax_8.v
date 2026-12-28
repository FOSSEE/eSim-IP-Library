// --- argmax_8.v ---
module argmax_8 (
    input  [7:0] in0,
    input  [7:0] in1,
    input  [7:0] in2,
    input  [7:0] in3,
    input  [7:0] in4,
    input  [7:0] in5,
    input  [7:0] in6,
    input  [7:0] in7,

    output reg [7:0] max_value,
    output reg [2:0] max_index,
    output reg valid
);

always @(*) begin

    max_value = in0;
    max_index = 3'd0;

    if (in1 > max_value) begin
        max_value = in1;
        max_index = 3'd1;
    end

    if (in2 > max_value) begin
        max_value = in2;
        max_index = 3'd2;
    end

    if (in3 > max_value) begin
        max_value = in3;
        max_index = 3'd3;
    end

    if (in4 > max_value) begin
        max_value = in4;
        max_index = 3'd4;
    end

    if (in5 > max_value) begin
        max_value = in5;
        max_index = 3'd5;
    end

    if (in6 > max_value) begin
        max_value = in6;
        max_index = 3'd6;
    end

    if (in7 > max_value) begin
        max_value = in7;
        max_index = 3'd7;
    end

    valid = 1'b1;

end

endmodule
