`timescale 1ns/1ps
module tb_kyber_ntt_combined;

    reg         clk = 0;
    reg         rst_n = 0;
    reg         start = 0;
    reg  [1:0]  mode = 0;
    reg  [11:0] din = 0;
    reg         din_valid = 0;
    wire        din_ready;
    wire [11:0] dout;
    wire        dout_valid;
    reg         dout_ready = 1;
    wire        done;

    kyber_ntt_top dut (
        .clk(clk), .rst_n(rst_n), .start(start), .mode(mode),
        .din(din), .din_valid(din_valid), .din_ready(din_ready),
        .dout(dout), .dout_valid(dout_valid), .dout_ready(dout_ready),
        .done(done)
    );

    always #5 clk = ~clk; // 100 MHz clock

    reg [11:0] vec_a    [0:255];
    reg [11:0] out_data [0:255];
    reg [11:0] original [0:255];

    integer i, cap_idx, errors, cycle_count;

    // Background capture
    always @(posedge clk) begin
        if (dout_valid && dout_ready && cap_idx < 256) begin
            out_data[cap_idx] <= dout;
            cap_idx <= cap_idx + 1;
        end
    end

    // ---------------------------------------------------------------------
    // Task: Run transform
    // ---------------------------------------------------------------------
    task run_transform;
        input [1:0] m;
        input [127:0] test_name;
        begin
            $display("  [>] Starting %0s (Mode: %0d)...", test_name, m);
            
            @(negedge clk); start = 1; mode = m;
            @(negedge clk); start = 0;
            for (i = 0; i < 256; i = i + 1) begin
                din = vec_a[i]; din_valid = 1;
                @(negedge clk);
                if (i < 255) while (!din_ready) @(negedge clk);
            end
            din_valid = 0;

            cap_idx = 0; dout_ready = 1; cycle_count = 0;
            @(posedge clk); 
            while (!dout_valid) begin 
                @(posedge clk); 
                cycle_count = cycle_count + 1;
            end
            $display("  [>] Compute complete in %0d cycles. Storing...", cycle_count);

            while (cap_idx < 256) @(posedge clk);
            dout_ready = 0;
            
            wait (done); @(posedge clk);
            $display("  [>] Store complete. FSM returned to IDLE.");
        end
    endtask

    // ---------------------------------------------------------------------
    // Task: Print INPUT array
    // ---------------------------------------------------------------------
    task print_input;
        begin
            $write("  [<] Input: ");
            for (integer j = 0; j < 4; j = j + 1) $write("%0d ", original[j]);
            $write("... ");
            for (integer j = 252; j < 256; j = j + 1) $write("%0d ", original[j]);
            $write("\n");
        end
    endtask

    // ---------------------------------------------------------------------
    // Task: Print OUTPUT array
    // ---------------------------------------------------------------------
    task print_output;
        begin
            $write("  [<] Output: ");
            for (integer j = 0; j < 4; j = j + 1) $write("%0d ", out_data[j]);
            $write("... ");
            for (integer j = 252; j < 256; j = j + 1) $write("%0d ", out_data[j]);
            $write("\n");
        end
    endtask

    // ---------------------------------------------------------------------
    // MAIN TEST SEQUENCE
    // ---------------------------------------------------------------------
    initial begin
        $dumpfile("tb_kyber_ntt_combined.vcd");
        $dumpvars(0, tb_kyber_ntt_combined);

        $display("\n=======================================================");
        $display("   CRYSTALS-KYBER NTT CORE - COMPREHENSIVE STRESS TEST");
        $display("=======================================================");

        rst_n = 0; repeat(5) @(posedge clk); rst_n = 1; repeat(2) @(posedge clk);

        // -----------------------------------------------------------------
        // TEST 1: All Zeros
        // -----------------------------------------------------------------
        $display("\n--- TEST 1: All Zeros ---");
        for (i = 0; i < 256; i = i + 1) begin
            vec_a[i] = 12'd0;
            original[i] = 12'd0;
        end
        print_input();
        
        run_transform(2'd0, "NTT (Zeros)");
        
        errors = 0;
        for (i = 0; i < 256; i = i + 1) if (out_data[i] !== 12'd0) errors = errors + 1;
        print_output();
        
        if (errors == 0) $display("  [PASS] TEST 1: All outputs are 0.");
        else             $display("  [FAIL] TEST 1: %0d errors.", errors);

        // -----------------------------------------------------------------
        // TEST 2: All Max Values (q-1 = 3328)
        // -----------------------------------------------------------------
        $display("\n--- TEST 2: All Max Values (3328) ---");
        for (i = 0; i < 256; i = i + 1) begin
            vec_a[i] = 12'd3328;
            original[i] = 12'd3328;
        end
        print_input();
        
        run_transform(2'd0, "NTT (Max Values)");
        
        errors = 0;
        for (i = 0; i < 256; i = i + 1) if (out_data[i] === 12'd0) errors = errors + 1;
        print_output();
        
        if (errors < 256) $display("  [PASS] TEST 2: Generated non-zero output.");
        else              $display("  [FAIL] TEST 2: All outputs were 0.");

        // -----------------------------------------------------------------
        // TEST 3: Mid-Operation Reset
        // -----------------------------------------------------------------
        $display("\n--- TEST 3: Mid-Operation Reset ---");
        $display("  [>] Starting NTT and aborting after 50 cycles...");
        
        @(negedge clk); start = 1; mode = 2'd0;
        @(negedge clk); start = 0;
        
        for (i = 0; i < 50; i = i + 1) begin
            din = i; din_valid = 1;
            @(negedge clk);
        end
        
        $display("  [>] Asserting rst_n mid-flight!");
        rst_n = 0; din_valid = 0;
        @(posedge clk); @(posedge clk); 
        rst_n = 1; 
        repeat(2) @(posedge clk);

        if (din_ready === 1'b0 && dout_valid === 1'b0) 
            $display("  [PASS] TEST 3: FSM safely reset to IDLE.");
        else 
            $display("  [FAIL] TEST 3: FSM locked up after reset.");

        // -----------------------------------------------------------------
        // TEST 4: Random Round-Trip (NTT -> INTT)
        // -----------------------------------------------------------------
        $display("\n--- TEST 4: Random Round-Trip ---");
        for (i = 0; i < 256; i = i + 1) begin
            vec_a[i] = $urandom % 3329;
            original[i] = vec_a[i];
        end
        print_input();

        run_transform(2'd0, "Forward NTT");
        
        for (i = 0; i < 256; i = i + 1) vec_a[i] = out_data[i];
        
        run_transform(2'd1, "Inverse NTT");

        errors = 0;
        for (i = 0; i < 256; i = i + 1) begin
            if (((out_data[i] * 169) % 3329) !== original[i]) errors = errors + 1;
        end
        print_output();
        
        if (errors == 0) $display("  [PASS] TEST 4: INTT(NTT(x)) == x.");
        else             $display("  [FAIL] TEST 4: %0d errors.", errors);

        $display("\n=======================================================");
        $display("               ALL STRESS TESTS COMPLETE");
        $display("=======================================================\n");
        $finish;
    end
endmodule