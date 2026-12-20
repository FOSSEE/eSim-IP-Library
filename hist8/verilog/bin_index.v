module bin_index (
    input  [7:0] data_in,
    output [2:0] bin_sel
);
    assign bin_sel = data_in[7:5];
endmodule
