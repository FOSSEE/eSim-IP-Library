`timescale 1ns/1ps
// Self-checking testbench (plain Verilog-2001).
module tb_arq;
    reg        clk = 0, rst_n = 0;
    reg        send_req = 0;
    reg  [7:0] data_in = 0;
    reg  [3:0] loss_rate = 0;
    reg        arm_fwd = 0, arm_rev = 0;

    wire       busy, done, data_valid, tx_frame_valid, rx_ack_valid;
    wire [7:0] data_out;
    wire [15:0] retx_count;

    // one-shot directed drops, fired on the next frame / ACK
    wire force_drop_fwd = arm_fwd & tx_frame_valid;
    wire force_drop_rev = arm_rev & rx_ack_valid;

    arq_top dut (
        .clk(clk), .rst_n(rst_n), .send_req(send_req), .data_in(data_in),
        .loss_rate(loss_rate), .force_drop_fwd(force_drop_fwd), .force_drop_rev(force_drop_rev),
        .busy(busy), .done(done), .data_out(data_out), .data_valid(data_valid),
        .retx_count(retx_count), .tx_frame_valid(tx_frame_valid), .rx_ack_valid(rx_ack_valid));

    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (arm_fwd && tx_frame_valid) arm_fwd <= 1'b0;
        if (arm_rev && rx_ack_valid)   arm_rev <= 1'b0;
    end

    // scoreboard
    reg [7:0] exp_mem [0:255];
    integer   tx_n = 0, rx_n = 0, errors = 0;
    reg       done_seen = 0;

    always @(posedge clk) begin
        if (done) done_seen <= 1'b1;
        if (data_valid) begin
            if (rx_n >= tx_n) begin
                errors = errors + 1;
                $display("[%0t] ERROR: unexpected delivery 0x%02h (duplicate/extra)", $time, data_out);
            end else if (data_out !== exp_mem[rx_n]) begin
                errors = errors + 1;
                $display("[%0t] ERROR: word %0d got 0x%02h expected 0x%02h",
                         $time, rx_n, data_out, exp_mem[rx_n]);
            end
            rx_n = rx_n + 1;
        end
    end

    task send_word(input [7:0] d);
        integer guard;
        begin
            exp_mem[tx_n] = d;
            tx_n = tx_n + 1;
            @(negedge clk);
            done_seen = 0;
            data_in   = d;
            send_req  = 1;
            @(negedge clk);
            send_req  = 0;
            guard = 0;
            while (!done_seen && guard < 5000) begin
                @(posedge clk);
                guard = guard + 1;
            end
            if (!done_seen) begin
                errors = errors + 1;
                $display("[%0t] ERROR: timeout waiting for done on word 0x%02h", $time, d);
            end
            repeat (3) @(posedge clk);
        end
    endtask

    integer i;
    reg [15:0] retx_before;

    initial begin
        $dumpfile("arq.vcd");
        $dumpvars(0, tb_arq);
        repeat (3) @(posedge clk);
        rst_n = 1;
        repeat (2) @(posedge clk);

        // Test 1: clean channel
        $display("Test 1: no loss");
        for (i = 0; i < 4; i = i + 1) send_word(8'hA0 + i);
        if (retx_count !== 0) begin
            errors = errors + 1; $display("ERROR: unexpected retransmissions");
        end

        // Test 2: lose one data frame
        $display("Test 2: one frame lost");
        retx_before = retx_count;
        arm_fwd = 1;
        send_word(8'h5A);
        if (retx_count <= retx_before) begin
            errors = errors + 1; $display("ERROR: expected a retransmission");
        end

        // Test 3: lose one ACK (receiver must not deliver the duplicate)
        $display("Test 3: one ACK lost");
        retx_before = retx_count;
        arm_rev = 1;
        send_word(8'hC3);
        if (retx_count <= retx_before) begin
            errors = errors + 1; $display("ERROR: expected a retransmission");
        end

        // Test 4: random loss both directions
        $display("Test 4: random loss (6/16)");
        loss_rate = 4'd6;
        for (i = 0; i < 20; i = i + 1) send_word($random);
        loss_rate = 4'd0;

        if (rx_n !== tx_n) begin
            errors = errors + 1;
            $display("ERROR: delivered %0d words, sent %0d", rx_n, tx_n);
        end

        $display("Sent %0d, delivered %0d, retransmissions %0d", tx_n, rx_n, retx_count);
        if (errors == 0) $display("PASS: all tests passed");
        else             $display("FAIL: %0d error(s)", errors);
        $finish;
    end

    initial begin
        #5000000;
        $display("FAIL: global watchdog expired");
        $finish;
    end
endmodule
