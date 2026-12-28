// --- pdwb76.v ---
module pdwb76 (
    input wire clk,
    input wire rst,

    input wire pulse_valid,

    input wire [31:0] toa_in,
    input wire [15:0] pw_in,
    input wire [15:0] freq_in,
    input wire [11:0] amplitude_in,

    output reg [75:0] pdw_out,
    output reg pdw_valid
);

always @(posedge clk or posedge rst)
begin

    if (rst)
    begin
        pdw_out <= 76'b0;
        pdw_valid <= 1'b0;
    end

    else
    begin

        pdw_valid <= 1'b0;

        if (pulse_valid)
        begin

            pdw_out <= {
                toa_in,
                pw_in,
                freq_in,
                amplitude_in
            };

            pdw_valid <= 1'b1;

        end

    end

end

endmodule
