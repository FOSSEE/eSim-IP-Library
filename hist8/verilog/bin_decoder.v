module bin_decoder (
    input        en,
    input  [2:0] bin_sel,
    output [7:0] bin_en
);
    assign bin_en[0] = en & (bin_sel == 3'd0);
    assign bin_en[1] = en & (bin_sel == 3'd1);
    assign bin_en[2] = en & (bin_sel == 3'd2);
    assign bin_en[3] = en & (bin_sel == 3'd3);
    assign bin_en[4] = en & (bin_sel == 3'd4);
    assign bin_en[5] = en & (bin_sel == 3'd5);
    assign bin_en[6] = en & (bin_sel == 3'd6);
    assign bin_en[7] = en & (bin_sel == 3'd7);
endmodule
