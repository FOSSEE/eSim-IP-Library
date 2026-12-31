// histogram_tb.v
// Self-checking testbench for histogram_top.
`timescale 1ns/1ps
module histogram_tb;
    reg         clk;
    reg         rst_n;
    reg         clear;
    reg         data_valid;
    reg  [7:0]  data_in;
    reg  [2:0]  rd_addr;
    wire [15:0] rd_data;

    reg [15:0] expected [0:7];
    integer i, errors;

    histogram_top dut (
        .clk(clk), .rst_n(rst_n), .clear(clear),
        .data_valid(data_valid), .data_in(data_in),
        .rd_addr(rd_addr), .rd_data(rd_data)
    );

    // 10 ns clock
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Send one sample and update the expected model
    task send;
        input [7:0] v;
        begin
            @(negedge clk);
            data_in    = v;
            data_valid = 1'b1;
            expected[v[7:5]] = expected[v[7:5]] + 1;
            @(negedge clk);
            data_valid = 1'b0;
        end
    endtask

    // Compare all 8 bins against the expected model
    task check_all;
        begin
            for (i = 0; i < 8; i = i + 1) begin
                rd_addr = i[2:0];
                #1;
                if (rd_data !== expected[i]) begin
                    $display("FAIL bin%0d: got %0d, expected %0d", i, rd_data, expected[i]);
                    errors = errors + 1;
                end else
                    $display("ok   bin%0d = %0d", i, rd_data);
            end
        end
    endtask

    initial begin
        $dumpfile("histogram_tb.vcd");
        $dumpvars(0, histogram_tb);

        errors = 0;
        for (i = 0; i < 8; i = i + 1) expected[i] = 0;
        clear = 0; data_valid = 0; data_in = 0; rd_addr = 0;
        rst_n = 0;
        #22 rst_n = 1;

        // Test 1: samples spread over all bins
        send(8'd10);  send(8'd20);  send(8'd31);   // bin0 x3
        send(8'd32);  send(8'd63);                 // bin1 x2
        send(8'd64);                               // bin2 x1
        send(8'd100); send(8'd100); send(8'd127);  // bin3 x3
        send(8'd130);                              // bin4 x1
        send(8'd160); send(8'd191);                // bin5 x2
        send(8'd200); send(8'd200); send(8'd200); send(8'd224 - 8'd1); // bin6 x4
        send(8'd255); send(8'd255); send(8'd240); send(8'd224); send(8'd250); // bin7 x5
        $display("--- Test 1: counts after 21 samples ---");
        check_all;

        // Test 2: data_valid = 0 must not count
        @(negedge clk);
        data_in = 8'hFF; data_valid = 1'b0;
        repeat (3) @(negedge clk);
        $display("--- Test 2: no count when data_valid = 0 ---");
        check_all;

        // Test 3: synchronous clear
        @(negedge clk) clear = 1'b1;
        @(negedge clk) clear = 1'b0;
        for (i = 0; i < 8; i = i + 1) expected[i] = 0;
        $display("--- Test 3: after clear ---");
        check_all;

        // Test 4: counting restarts after clear
        send(8'd5); send(8'd250); send(8'd250);
        $display("--- Test 4: restart after clear ---");
        check_all;

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("TESTS FAILED: %0d error(s)", errors);
        $finish;
    end
endmodule
