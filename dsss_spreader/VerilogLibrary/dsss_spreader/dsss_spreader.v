// --- dsss_spreader.v ---
module dsss_spreader (
    input wire clk,
    input wire reset,
    input wire enable,
    input wire data_in,
    input wire data_valid,

    output reg chip_out,
    output reg chip_valid
);

    // 7-chip PN sequence
    localparam [6:0] PN_CODE = 7'b1110100;

    reg [2:0] chip_count;
    reg current_data;
    reg spreading;

    wire pn_bit;

    assign pn_bit = PN_CODE[6-chip_count];

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            chip_count  <= 3'd0;
            current_data <= 1'b0;
            spreading   <= 1'b0;
            chip_out    <= 1'b0;
            chip_valid  <= 1'b0;
        end

        else begin
            chip_valid <= 1'b0;

            if (enable) begin

                // Accept input data
                if (!spreading && data_valid) begin
                    current_data <= data_in;
                    chip_count <= 3'd0;
                    spreading <= 1'b1;
                end

                // Generate spread chips
                else if (spreading) begin

                    chip_out <= current_data ^ pn_bit;
                    chip_valid <= 1'b1;

                    if (chip_count == 3'd6) begin
                        chip_count <= 3'd0;
                        spreading <= 1'b0;
                    end
                    else begin
                        chip_count <= chip_count + 1'b1;
                    end

                end
            end
        end
    end

endmodule
