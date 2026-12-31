// ============================================================
// tb_chacha20.v
// Self-checking testbench for chacha20_core / chacha20_qr
//   Test 1: quarter round                 (RFC 8439 sec 2.1.1)
//   Test 2: full block function, 16 words (RFC 8439 sec 2.3.2)
//   Test 3: all-zero key/nonce/counter    (RFC 8439 A.1 #1, word 0)
//   Test 4: reset in the middle of a run, then re-run Test 2
// A watchdog stops the run if done never rises.
// ============================================================
`timescale 1ns/1ps
module tb_chacha20;
    reg         clk = 0;
    reg         rst;
    reg         wr_en;
    reg  [3:0]  wr_addr;
    reg  [31:0] wr_data;
    reg         start;
    reg  [3:0]  rd_addr;
    wire [31:0] rd_data;
    wire        busy, done;

    // quarter-round test signals
    wire [31:0] qa, qb, qc, qd;

    chacha20_core dut (
        .clk(clk), .rst(rst), .wr_en(wr_en), .wr_addr(wr_addr),
        .wr_data(wr_data), .start(start), .rd_addr(rd_addr),
        .rd_data(rd_data), .busy(busy), .done(done)
    );

    chacha20_qr qr_test (
        .a_in(32'h11111111), .b_in(32'h01020304),
        .c_in(32'h9b8d6f43), .d_in(32'h01234567),
        .a_out(qa), .b_out(qb), .c_out(qc), .d_out(qd)
    );

    always #5 clk = ~clk;     // 100 MHz

    // ---------------- watchdog ----------------
    initial begin
        #1000000;
        $display("TIMEOUT: simulation stuck (done never rose?)");
        $finish;
    end

    // ---------------- bookkeeping ----------------
    reg [31:0] expected [0:15];
    integer i;
    integer err1, err2, err3, err4;
    integer blk_err;          // errors found by check_block / run_block

    // ---------------- tasks ----------------
    task write_reg(input [3:0] addr, input [31:0] data);
        begin
            @(negedge clk);
            wr_en = 1; wr_addr = addr; wr_data = data;
            @(negedge clk);
            wr_en = 0;
        end
    endtask

    // key = 00 01 02 ... 1f, counter = 1, nonce = 00:00:00:09:00:00:00:4a:00:00:00:00
    task load_rfc_2_3_2;
        begin
            write_reg(4'd0, 32'h03020100);
            write_reg(4'd1, 32'h07060504);
            write_reg(4'd2, 32'h0b0a0908);
            write_reg(4'd3, 32'h0f0e0d0c);
            write_reg(4'd4, 32'h13121110);
            write_reg(4'd5, 32'h17161514);
            write_reg(4'd6, 32'h1b1a1918);
            write_reg(4'd7, 32'h1f1e1d1c);
            write_reg(4'd8, 32'h00000001);   // counter
            write_reg(4'd9,  32'h09000000);  // nonce
            write_reg(4'd10, 32'h4a000000);
            write_reg(4'd11, 32'h00000000);
        end
    endtask

    // start pulse, check busy goes high, wait for done
    task run_block;
        begin
            @(negedge clk); start = 1;
            @(negedge clk); start = 0;
            @(negedge clk);
            if (busy !== 1'b1) begin
                $display("  FAIL: busy did not go high after start");
                blk_err = blk_err + 1;
            end
            wait (done == 1);
            @(negedge clk);
        end
    endtask

    // compare all 16 output words with expected[]
    task check_block;
        begin
            for (i = 0; i < 16; i = i + 1) begin
                rd_addr = i[3:0];
                #1;
                if (rd_data !== expected[i]) begin
                    $display("  word %0d: got %h  expected %h  MISMATCH", i, rd_data, expected[i]);
                    blk_err = blk_err + 1;
                end else
                    $display("  word %0d: %h  OK", i, rd_data);
                @(negedge clk);
            end
        end
    endtask

    // ---------------- main sequence ----------------
    initial begin
        $dumpfile("tb_chacha20.vcd");
        $dumpvars(0, tb_chacha20);

        err1 = 0; err2 = 0; err3 = 0; err4 = 0; blk_err = 0;
        rst = 1; wr_en = 0; wr_addr = 0; wr_data = 0; start = 0; rd_addr = 0;

        // expected output of RFC 8439 section 2.3.2
        expected[0]  = 32'he4e7f110; expected[1]  = 32'h15593bd1;
        expected[2]  = 32'h1fdd0f50; expected[3]  = 32'hc47120a3;
        expected[4]  = 32'hc7f4d1c7; expected[5]  = 32'h0368c033;
        expected[6]  = 32'h9aaa2204; expected[7]  = 32'h4e6cd4c3;
        expected[8]  = 32'h466482d2; expected[9]  = 32'h09aa9f07;
        expected[10] = 32'h05d7c214; expected[11] = 32'ha2028bd9;
        expected[12] = 32'hd19c12b5; expected[13] = 32'hb94e16de;
        expected[14] = 32'he883d0cb; expected[15] = 32'h4e3c50a2;

        // ---------- Test 1: quarter round ----------
        #1;
        if (qa === 32'hea2a92f4 && qb === 32'hcb1cf8ce &&
            qc === 32'h4581472e && qd === 32'h5881c4bb)
            $display("TEST 1 (quarter round)        : PASS");
        else begin
            $display("TEST 1 (quarter round)        : FAIL  %h %h %h %h", qa, qb, qc, qd);
            err1 = err1 + 1;
        end

        // ---------- Test 2: block function ----------
        repeat (3) @(negedge clk);
        rst = 0;
        load_rfc_2_3_2;
        blk_err = 0;
        run_block;
        check_block;
        err2 = blk_err;
        if (err2 == 0) $display("TEST 2 (block function)        : PASS");
        else           $display("TEST 2 (block function)        : FAIL (%0d errors)", err2);

        // ---------- Test 3: all-zero key / nonce / counter ----------
        for (i = 0; i < 12; i = i + 1) write_reg(i[3:0], 32'h0);
        blk_err = 0;
        run_block;
        rd_addr = 4'd0; #1;
        if (rd_data === 32'hade0b876)
            $display("TEST 3 (all-zero, word 0)     : PASS");
        else begin
            $display("TEST 3 (all-zero, word 0)     : FAIL  got %h  expected ade0b876", rd_data);
            blk_err = blk_err + 1;
        end
        err3 = blk_err;

        // ---------- Test 4: reset in the middle of a run ----------
        load_rfc_2_3_2;
        @(negedge clk); start = 1;
        @(negedge clk); start = 0;
        repeat (3) @(negedge clk);        // core is busy now
        rst = 1;
        @(negedge clk);
        if (busy !== 1'b0 || done !== 1'b0) begin
            $display("  FAIL: busy/done not cleared by reset (busy=%b done=%b)", busy, done);
            err4 = err4 + 1;
        end
        rst = 0;
        repeat (2) @(negedge clk);
        load_rfc_2_3_2;                   // reload in case reset cleared the key
        blk_err = 0;
        run_block;
        check_block;
        err4 = err4 + blk_err;
        if (err4 == 0) $display("TEST 4 (reset then re-run)     : PASS");
        else           $display("TEST 4 (reset then re-run)     : FAIL (%0d errors)", err4);

        // ---------- summary ----------
        if (err1 == 0 && err2 == 0 && err3 == 0 && err4 == 0)
            $display("ALL TESTS PASSED");
        else
            $display("TESTS FAILED: t1=%0d t2=%0d t3=%0d t4=%0d", err1, err2, err3, err4);

        repeat (5) @(negedge clk);
        $finish;
    end
endmodules