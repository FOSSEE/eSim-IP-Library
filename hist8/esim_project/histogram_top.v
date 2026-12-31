module histogram_top (
    input         clk,
    input         rst_n,
    input         clear,
    input         data_valid,
    input  [7:0]  data_in,
    input  [2:0]  rd_addr,
    output [15:0] rd_data
);
    wire [2:0]  bin_sel;
    wire [7:0]  bin_en;
    wire [15:0] c0, c1, c2, c3, c4, c5, c6, c7;

    bin_index u_index (
        .data_in(data_in),
        .bin_sel(bin_sel)
    );

    bin_decoder u_dec (
        .en(data_valid),
        .bin_sel(bin_sel),
        .bin_en(bin_en)
    );

    bin_counter #(.WIDTH(16)) u_bin0 (.clk(clk), .rst_n(rst_n), .clear(clear), .en(bin_en[0]), .count(c0));
    bin_counter #(.WIDTH(16)) u_bin1 (.clk(clk), .rst_n(rst_n), .clear(clear), .en(bin_en[1]), .count(c1));
    bin_counter #(.WIDTH(16)) u_bin2 (.clk(clk), .rst_n(rst_n), .clear(clear), .en(bin_en[2]), .count(c2));
    bin_counter #(.WIDTH(16)) u_bin3 (.clk(clk), .rst_n(rst_n), .clear(clear), .en(bin_en[3]), .count(c3));
    bin_counter #(.WIDTH(16)) u_bin4 (.clk(clk), .rst_n(rst_n), .clear(clear), .en(bin_en[4]), .count(c4));
    bin_counter #(.WIDTH(16)) u_bin5 (.clk(clk), .rst_n(rst_n), .clear(clear), .en(bin_en[5]), .count(c5));
    bin_counter #(.WIDTH(16)) u_bin6 (.clk(clk), .rst_n(rst_n), .clear(clear), .en(bin_en[6]), .count(c6));
    bin_counter #(.WIDTH(16)) u_bin7 (.clk(clk), .rst_n(rst_n), .clear(clear), .en(bin_en[7]), .count(c7));

    readout_mux #(.WIDTH(16)) u_mux (
        .rd_addr(rd_addr),
        .count0(c0), .count1(c1), .count2(c2), .count3(c3),
        .count4(c4), .count5(c5), .count6(c6), .count7(c7),
        .rd_data(rd_data)
    );
endmodule
