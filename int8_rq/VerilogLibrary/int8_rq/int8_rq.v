// --- int8_rq.v ---
module int8_rq (
    input clk,
    input reset,
    input valid_in,

    input signed [31:0] data_in,
    input signed [7:0] scale,
    input [4:0] shift,

    output reg signed [7:0] data_out,
    output reg valid_out
);

    reg signed [39:0] product;
    reg signed [39:0] rounded;
    reg signed [39:0] shifted;

    always @(posedge clk) begin

        if (reset) begin
            data_out <= 0;
            valid_out <= 0;
        end

        else begin
            valid_out <= valid_in;

            if (valid_in) begin

                product = data_in * scale;

                // Rounding before right shift
                if (shift != 0)
                    rounded = product + (40'sd1 <<< (shift - 1));
                else
                    rounded = product;

                shifted = rounded >>> shift;

                // Saturation
                if (shifted > 127)
                    data_out <= 127;

                else if (shifted < -128)
                    data_out <= -128;

                else
                    data_out <= shifted[7:0];

            end
        end
    end

endmodule
