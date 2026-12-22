// --- leading_zero_detector.v ---

module leading_zero_detector (
    input  wire [7:0] A,
    output reg  [3:0] count,
    output reg        valid
);

    always @(*) begin
        valid = 1'b1;
        count = 4'd0;

        if (A[7])
            count = 4'd0;
        else if (A[6])
            count = 4'd1;
        else if (A[5])
            count = 4'd2;
        else if (A[4])
            count = 4'd3;
        else if (A[3])
            count = 4'd4;
        else if (A[2])
            count = 4'd5;
        else if (A[1])
            count = 4'd6;
        else if (A[0])
            count = 4'd7;
        else begin
            count = 4'd8;
            valid = 1'b0;
        end
    end

endmodule


