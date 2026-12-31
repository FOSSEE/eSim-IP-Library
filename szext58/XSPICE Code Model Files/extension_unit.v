// --- extension_unit.v ---

module extension_unit (
    input  wire [3:0] data_in,
    input  wire       mode,
    output wire [7:0] data_out
);

    assign data_out = mode ?
                      {{4{data_in[3]}}, data_in} :
                      {4'b0000, data_in};

endmodule


