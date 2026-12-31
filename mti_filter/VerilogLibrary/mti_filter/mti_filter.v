// --- mti_filter.v ---
`timescale 1ns / 1ps

module mti_filter(

    input clk,
    input rst_n,
    input enable,
    input in_valid,

    input signed [15:0] sample_in,

    output reg out_valid,
    output reg signed [16:0] sample_out

);

    reg signed [15:0] previous_sample;

    wire signed [16:0] current_extended;
    wire signed [16:0] previous_extended;

    assign current_extended =
        {sample_in[15], sample_in};

    assign previous_extended =
        {previous_sample[15], previous_sample};

    always @(posedge clk or negedge rst_n)
    begin

        if (!rst_n)
        begin

            previous_sample <= 16'sd0;
            sample_out <= 17'sd0;
            out_valid <= 1'b0;

        end

        else
        begin

            out_valid <= 1'b0;

            if (enable && in_valid)
            begin

                sample_out <=
                    current_extended - previous_extended;

                previous_sample <= sample_in;

                out_valid <= 1'b1;

            end

        end

    end

endmodule
