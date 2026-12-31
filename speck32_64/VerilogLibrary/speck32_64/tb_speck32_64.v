`timescale 1ns/1ps

module speck32_64_tb;

    reg clk;
    reg rst_n;
    reg start;

    reg [31:0] plaintext;
    reg [63:0] key;

    wire [31:0] ciphertext;
    wire busy;
    wire done;

    integer pass_count;
    integer fail_count;

    // DUT instantiation
    speck32_64 DUT (

        .clk(clk),
        .rst_n(rst_n),
        .start(start),

        .plaintext(plaintext),
        .key(key),

        .ciphertext(ciphertext),
        .busy(busy),
        .done(done)

    );

    // Clock generation
    always #5 clk = ~clk;

    initial begin

        clk = 0;
        rst_n = 0;
        start = 0;

        plaintext = 32'd0;
        key = 64'd0;

        pass_count = 0;
        fail_count = 0;

        // Waveform generation
        $dumpfile("speck32_64.vcd");
        $dumpvars(0, speck32_64_tb);

        $display("--------------------------------------");
        $display(" SPECK32/64 LIGHTWEIGHT CIPHER TEST ");
        $display("--------------------------------------");

        // Reset
        #20;
        rst_n = 1;

        #10;

        // TEST 1: Standard reference vector
        $display("\nTEST 1: Standard Reference Vector");

        plaintext = 32'h6574694C;
        key = 64'h1918111009080100;

        start = 1;

        @(posedge clk);
        #1;
        start = 0;

        wait(done == 1'b1);

        #1;

        $display("Plaintext  : %h", plaintext);
        $display("Key        : %h", key);
        $display("Ciphertext : %h", ciphertext);
        $display("Expected   : A86842F2");

        if (ciphertext === 32'hA86842F2) begin

            $display("TEST 1: PASS");
            pass_count = pass_count + 1;

        end

        else begin

            $display("TEST 1: FAIL");
            fail_count = fail_count + 1;

        end

        // TEST 2: Busy signal
        $display("\nTEST 2: Busy Signal");

        if (busy === 1'b0) begin

            $display("TEST 2: PASS");
            pass_count = pass_count + 1;

        end

        else begin

            $display("TEST 2: FAIL");
            fail_count = fail_count + 1;

        end

        // TEST 3: Second encryption
        $display("\nTEST 3: Second Encryption");

        @(negedge clk);

        plaintext = 32'h12345678;
        key = 64'h0F0E0D0C0B0A0908;

        start = 1;

        @(posedge clk);
        #1;
        start = 0;

        wait(done == 1'b1);

        #1;

        $display("Plaintext  : %h", plaintext);
        $display("Key        : %h", key);
        $display("Ciphertext : %h", ciphertext);

        if ((^ciphertext !== 1'bx) &&
            (ciphertext !== 32'hA86842F2)) begin

            $display("TEST 3: PASS");
            pass_count = pass_count + 1;

        end

        else begin

            $display("TEST 3: FAIL");
            fail_count = fail_count + 1;

        end

        // Final report
        #20;

        $display("\n--------------------------------------");
        $display("          FINAL TEST REPORT");
        $display("--------------------------------------");

        $display("Total Tests : 3");
        $display("Passed      : %0d", pass_count);
        $display("Failed      : %0d", fail_count);

        if (fail_count == 0)
            $display("RESULT: ALL TESTS PASSED");
        else
            $display("RESULT: TESTING FAILED");

        $display("--------------------------------------");

        $finish;

    end

    // Simulation timeout
    initial begin

        #10000;

        $display("ERROR: Simulation Timeout");
        $finish;

    end

endmodule