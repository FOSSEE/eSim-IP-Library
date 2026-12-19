
`timescale 1ns/1ps

module tb_packet_framer;

    reg clk;
    reg rst;
    reg enable;
    reg [7:0] data_in;

    wire [7:0] framed_data;
    wire valid;

    packet_framer uut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .data_in(data_in),
        .framed_data(framed_data),
        .valid(valid)
    );

    // 10 ns clock period
    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim_out.vcd");
        $dumpvars(0, tb_packet_framer);

        clk = 0;
        rst = 1;
        enable = 0;
        data_in = 8'hB3;

        // Apply reset
        repeat (2) @(negedge clk);
        rst = 0;

        // Assert enable
        @(negedge clk);
        enable = 1;

        // SOF state
        @(posedge clk);
        #1;
        $display("SOF check:  framed_data=%h valid=%b",
                 framed_data, valid);

        // DATA state
        @(posedge clk);
        #1;
        $display("DATA check: framed_data=%h valid=%b",
                 framed_data, valid);

        // EOF state
        @(posedge clk);
        #1;
        $display("EOF check:  framed_data=%h valid=%b",
                 framed_data, valid);

        // IDLE state
        @(posedge clk);
        #1;
        $display("IDLE check: framed_data=%h valid=%b",
                 framed_data, valid);

        $finish;
    end

endmodule
