`timescale 1ns/1ps
module tb_dma_latency;
    reg clk = 0, rst_n = 0, start = 0, response = 0, wr_ready = 0;
    reg [31:0] data_in = 0;
    wire rd, wr, busy, done;
    wire [31:0] rd_addr, wr_addr, data_out;

`ifdef TEST_RTL
    dma_controller dut (
`else
    dmactrl118100 dut (
`endif
        .clk(clk), .rst_n(rst_n), .start(start), .src_addr(32'h1000),
        .dst_addr(32'h2000), .word_count(16'd1), .rd_valid(rd),
        .rd_ready(1'b1), .rd_addr(rd_addr), .rd_data(data_in),
        .rd_data_valid(response), .wr_valid(wr), .wr_ready(wr_ready),
        .wr_addr(wr_addr), .wr_data(data_out), .busy(busy), .done(done)
    );
    always #5 clk = ~clk;

    task check_latency(input integer cycles);
        begin
            start = 1;
            @(negedge clk);
            start = 0;
            if (rd !== 1 || rd_addr !== 32'h1000 || busy !== 1)
                $fatal(1, "Missing read request");
            repeat (cycles) begin
                @(negedge clk);
                if ({rd, wr, busy, done} !== 4'b0010)
                    $fatal(1, "Unexpected activity before read response");
            end
            // For zero latency the request and response share a rising edge.
            data_in = 32'hABCD1234;
            response = 1;
            @(negedge clk);
            response = 0;
            data_in = 0;
            repeat (3) begin
                if ({rd, wr, busy, done} !== 4'b0110 ||
                    wr_addr !== 32'h2000 || data_out !== 32'hABCD1234)
                    $fatal(1, "Lost or unstable write at latency %0d", cycles);
                @(negedge clk);
            end
            wr_ready = 1;
            @(negedge clk);
            wr_ready = 0;
            if ({rd, wr, busy, done} !== 4'b0001)
                $fatal(1, "Incorrect completion");
            @(negedge clk);
            if ({rd, wr, busy, done} !== 4'b0000)
                $fatal(1, "Expected idle after completion pulse");
            $display("PASS DMA: %0d cycle read latency and stalled write", cycles);
        end
    endtask

    initial begin
        repeat (2) @(negedge clk);
        rst_n = 1;
        check_latency(0);
        check_latency(1);
        check_latency(4);
        $finish;
    end
endmodule
