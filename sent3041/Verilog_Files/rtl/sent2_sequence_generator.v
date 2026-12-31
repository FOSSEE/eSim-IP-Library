`timescale 1ns/1ps

module sent2_sequence_generator (
    input  wire        clk,
    input  wire        reset,
    input  wire        data_valid,

    output wire [23:0] sensor_data_out,
    output reg  [1:0]  test_case,
    output wire        sequence_done
);

    reg data_valid_d;
    wire data_valid_rise = data_valid & ~data_valid_d;

    reg sequence_done_reg;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            data_valid_d      <= 1'b0;
            test_case         <= 2'd1;
            sequence_done_reg <= 1'b0;
        end else begin
            data_valid_d <= data_valid;
            if (data_valid_rise) begin
                if (test_case < 2'd3)
                    test_case <= test_case + 1'b1;
                else
                    sequence_done_reg <= 1'b1;
            end
        end
    end

    assign sequence_done = sequence_done_reg;
    
    assign sensor_data_out = (test_case == 2'd1) ? 24'h2A9C63 :
                             (test_case == 2'd2) ? 24'h1357B9 :
                                                   24'hF0A5C3;

endmodule