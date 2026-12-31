`timescale 1ns/1ps

module tb_keccak_stress;

    reg clk;
    reg rst_n;

    reg  [1:0]  mode;
    reg  [15:0] sq_words;
    reg         start;
    reg         in_valid;
    reg  [7:0]  in_byte;
    reg         in_last;
    reg         out_ready;

    wire        in_ready;
    wire        out_valid;
    wire [63:0] out_word;
    wire        busy;
    wire        done;

    integer fd;
    integer num_tests;
    integer i, j, k;
    integer msg_len;
    integer exp_sq_words;
    integer exp_word_count;
    integer errors;
    integer rnd;
    integer timeout;
    
    // File reading variables
    integer read_mode;
    reg [7:0]  read_bytes [0:511];
    reg [63:0] read_words [0:15];

    keccak_top u_dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .mode      (mode),
        .sq_words  (sq_words),
        .start     (start),
        .in_valid  (in_valid),
        .in_byte   (in_byte),
        .in_last   (in_last),
        .in_ready  (in_ready),
        .out_valid (out_valid),
        .out_word  (out_word),
        .out_ready (out_ready),
        .busy      (busy),
        .done      (done)
    );

    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;

    // Reset Task
    task do_reset;
        begin
            rst_n = 0;
            start = 0;
            in_valid = 0;
            in_byte = 0;
            in_last = 0;
            out_ready = 0;
            repeat(4) @(posedge clk);
            rst_n = 1;
            repeat(2) @(posedge clk);
        end
    endtask

    initial begin
        errors = 0;
        fd = $fopen("stress_vectors.txt", "r");
        if (fd == 0) begin
            $display("ERROR: Could not open stress_vectors.txt. Run gen_stress.py first!");
            $finish;
        end

        // Read number of tests
        k = $fscanf(fd, "%d\n", num_tests);
        $display("Starting Stress Test: %0d vectors found.\n", num_tests);
        
        do_reset;

        for (i = 0; i < num_tests; i = i + 1) begin
            // Read test header
            k = $fscanf(fd, "%d %d %d", read_mode, msg_len, exp_sq_words);
            
            // Read input bytes
            for (j = 0; j < msg_len; j = j + 1) begin
                k = $fscanf(fd, "%h", read_bytes[j]);
            end
            
            // Determine expected output length
            if (read_mode == 0) exp_word_count = 4;
            else if (read_mode == 1) exp_word_count = 8;
            else exp_word_count = exp_sq_words;
            
            // Read expected output words
            for (j = 0; j < exp_word_count; j = j + 1) begin
                k = $fscanf(fd, "%h", read_words[j]);
            end

            $display("[Test %0d] Mode=%0d, Len=%0d bytes, Expect %0d words", 
                     i+1, read_mode, msg_len, exp_word_count);

            // ---------------------------------------------------------
            // 1. Configure DUT (AXI-style start handshake)
            // ---------------------------------------------------------
            @(negedge clk);
            mode = read_mode;
            sq_words = exp_sq_words;
            start = 1;
            
            // Hold start high until the core acknowledges it by going busy
            timeout = 0;
            while (!busy && timeout < 100) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            
            @(negedge clk);
            start = 0;

            // ---------------------------------------------------------
            // 2. Stream Data (with random backpressure)
            // ---------------------------------------------------------
            for (j = 0; j < msg_len; j = j + 1) begin
                // Apply random delay to simulate a busy host
                rnd = $urandom_range(0, 2);
                repeat(rnd) @(posedge clk);

                @(negedge clk);
                in_valid = 1;
                in_byte = read_bytes[j];
                in_last = (j == msg_len - 1) ? 1 : 0;
                
                // Print bytes (show first 4 and last 4 if message is long)
                if (msg_len <= 8 || j < 4 || j >= msg_len - 4) begin
                    $display("  TX Byte[%0d] : 0x%02X (last=%0d, delay=%0d)", 
                             j, in_byte, in_last, rnd);
                end else if (j == 4) begin
                    $display("  ... (skipping middle bytes) ...");
                end
                
                // Wait for in_ready before advancing
                timeout = 0;
                while (!in_ready && timeout < 5000) begin
                    @(posedge clk);
                    timeout = timeout + 1;
                end
                if (timeout >= 5000) $display("  WARNING: Timeout waiting for in_ready at byte %0d", j);
                
                @(negedge clk);
                in_valid = 0;
                in_last = 0;
            end
            
            // Handle empty message edge case
            if (msg_len == 0) begin
                rnd = $urandom_range(0, 2);
                repeat(rnd) @(posedge clk);
                @(negedge clk);
                in_last = 1;
                repeat(2) @(negedge clk);
                in_last = 0;
                $display("  TX Empty Message (last=1)");
            end

            // ---------------------------------------------------------
            // 3. Squeeze Data (with random out_ready stalls)
            // ---------------------------------------------------------
            for (j = 0; j < exp_word_count; j = j + 1) begin
                // Randomly stall out_ready
                rnd = $urandom_range(0, 2);
                repeat(rnd) @(negedge clk);
                out_ready = 1;
                
                // Wait for out_valid
                timeout = 0;
                while (!out_valid && timeout < 5000) begin
                    @(posedge clk);
                    timeout = timeout + 1;
                end
                if (timeout >= 5000) $display("  WARNING: Timeout waiting for out_valid at word %0d", j);
                
                // Verify the data
                if (out_word !== read_words[j]) begin
                    $display("  FAIL RX Word[%0d] : 0x%016X (Expected 0x%016X)", 
                             j, out_word, read_words[j]);
                    errors = errors + 1;
                end else begin
                    $display("  RX Word[%0d] : 0x%016X (PASS, delay=%0d)", 
                             j, out_word, rnd);
                end
                
                @(negedge clk);
                out_ready = 0;
            end

            // Wait for done pulse
            timeout = 0;
            while (!done && timeout < 1000) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            
            // Small gap between tests
            repeat(5) @(posedge clk);
            $display("");
        end
        
        $fclose(fd);
        
        $display("=============================================");
        if (errors == 0) $display("  ALL STRESS TESTS PASSED");
        else             $display("  %0d ERRORS DETECTED", errors);
        $display("=============================================\n");
        
        $finish;
    end

    // Watchdog
    initial begin
        #50000000; // 50 ms
        $display("GLOBAL TIMEOUT");
        $finish;
    end

endmodule