`timescale 1ns/1ps

// =============================================================================
// Testbench: dpcm_decoder_tb
// Description: Comprehensive verification of DPCM Decoder module
//              - Positive differential values (+1 to +7)
//              - Negative differential values (-1 to -8)
//              - Zero differential code (0)
//              - Minimum 4-bit signed code (-8) and maximum code (+7)
//              - Upper output clipping at 255
//              - Lower output clipping at 0
//              - Reset and predictor initialization (128)
//              - Valid and invalid code cycles (idle holding verification)
//              - Consecutive streaming code transfers
//              - Mid-operation reset recovery
// =============================================================================

module dpcm_decoder_tb;

    localparam CLK_PERIOD=10; // 100 MHz clock

    // DUT Signals
    reg clk;
    reg rst;
    reg code_valid;
    reg [3:0] code_in;
    wire [7:0] recon_out;
    wire recon_vld;

    // Scoreboard tracking variables
    integer test_id;
    integer pass_count;
    integer fail_count;
    integer total_tests;

    // Golden model state
    reg [7:0] gold_predictor;
    reg [7:0] last_recon_out;

    // Instantiate DUT
    dpcm_decoder #(
        .INITIAL_PREDICTOR(8'd128),
        .QUANT_STEP(16)
    ) dut (
        .clk(clk),
        .rst(rst),
        .code_valid(code_valid),
        .code_in(code_in),
        .recon_out(recon_out),
        .recon_vld(recon_vld)
    );

    // Clock generation
    initial begin
        clk=1'b0;
        forever #(CLK_PERIOD/2) clk=~clk;
    end

    // VCD waveform dump
    reg [1023:0] vcd_file;
    initial begin
        if ($value$plusargs("dumpfile=%s", vcd_file)) begin
            $dumpfile(vcd_file);
        end else begin
            $dumpfile("waveforms/dpcm_decoder.vcd");
        end
        $dumpvars(0, dpcm_decoder_tb);
    end

    // -------------------------------------------------------------------------
    // Golden reference calculation function
    // -------------------------------------------------------------------------
    task compute_golden_decoder;
        input signed [3:0] cin;
        output [7:0] exp_recon;
        reg signed [9:0] g_code_ext;
        reg signed [9:0] g_scaled;
        reg signed [9:0] g_unclamped;
        begin
            g_code_ext={{6{cin[3]}}, cin};
            g_scaled=g_code_ext<<<4; // Multiply by 16
            g_unclamped=$signed({2'b00, gold_predictor})+g_scaled;

            if (g_unclamped<10'sd0)
                exp_recon=8'd0;
            else if (g_unclamped>10'sd255)
                exp_recon=8'd255;
            else
                exp_recon=g_unclamped[7:0];
        end
    endtask

    // -------------------------------------------------------------------------
    // Task: Apply code and verify registered reconstructed output
    // -------------------------------------------------------------------------
    task send_and_check;
        input signed [3:0] cin;
        input [8*80-1:0] test_desc;
        input integer idle_cycles;
        reg [7:0] expected_recon;
        integer i;
        begin
            test_id=test_id+1;
            total_tests=total_tests+1;

            // Compute expected golden output
            compute_golden_decoder(cin, expected_recon);

            // Drive inputs synchronously on negative edge
            @(negedge clk);
            code_in<=cin;
            code_valid<=1'b1;

            // Clock edge where DUT registers the input
            @(posedge clk);
            #1; // Output available after clock edge (1-cycle latency)

            if (recon_vld!==1'b1) begin
                $display("[FAIL] Test %0d (%0s): Expected recon_vld=1, got %b at time %0t",
                         test_id, test_desc, recon_vld, $time);
                fail_count=fail_count+1;
            end else if (recon_out!==expected_recon) begin
                $display("[FAIL] Test %0d (%0s): Code=%0d, Pred=%0d | Exp Recon=%0d | Got Recon=%0d at time %0t",
                         test_id, test_desc, cin, gold_predictor, expected_recon,
                         recon_out, $time);
                fail_count=fail_count+1;
            end else begin
                $display("[PASS] Test %0d (%0s): Code=%0d, Pred=%0d -> Recon=%0d",
                         test_id, test_desc, cin, gold_predictor, recon_out);
                pass_count=pass_count+1;
            end

            // Update golden predictor and saved output
            gold_predictor=expected_recon;
            last_recon_out=recon_out;

            // Deassert valid
            @(negedge clk);
            code_valid<=1'b0;

            // Check hold behavior during idle cycles
            for (i=0; i<idle_cycles; i=i+1) begin
                @(posedge clk);
                #1;
                total_tests=total_tests+1;
                if (recon_vld!==1'b0) begin
                    $display("[FAIL] Test %0d idle cycle %0d: Expected valid=0, got %b",
                             test_id, i, recon_vld);
                    fail_count=fail_count+1;
                end else if (recon_out!==last_recon_out) begin
                    $display("[FAIL] Test %0d idle cycle %0d: Reconstructed sample changed while valid=0!",
                             test_id, i);
                    fail_count=fail_count+1;
                end else begin
                    pass_count=pass_count+1;
                end
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // Main Test Stimulus
    // -------------------------------------------------------------------------
    integer k;
    reg [7:0] exp_r;

    initial begin
        // Initialize scoreboard
        test_id=0;
        pass_count=0;
        fail_count=0;
        total_tests=0;

        // Drive initial signals
        clk=1'b0;
        rst=1'b1;
        code_valid=1'b0;
        code_in=4'sd0;
        gold_predictor=8'd128;

        $display("================================================================");
        $display("Starting DPCM Decoder Verification");
        $display("================================================================");

        // Reset sequence (asserted for 3 cycles)
        repeat (3) @(posedge clk);
        #1;

        // Check reset state
        total_tests=total_tests+1;
        if (recon_vld!==1'b0 || recon_out!==8'd128) begin
            $display("[FAIL] Reset state incorrect: recon=%0d (exp 128), valid=%b",
                     recon_out, recon_vld);
            fail_count=fail_count+1;
        end else begin
            $display("[PASS] Reset state verified: recon=128, valid=0");
            pass_count=pass_count+1;
        end

        @(negedge clk);
        rst<=1'b0;
        @(posedge clk);
        #1;

        // Test Set 1: Zero differential code (0)
        send_and_check(4'sd0, "Zero differential (no change)", 1);
        send_and_check(4'sd0, "Zero differential repeat", 2);

        // Test Set 2: Positive differential values (+1, +2, +3, +4)
        send_and_check(4'sd1, "Positive diff +1 (+16)", 1);
        send_and_check(4'sd2, "Positive diff +2 (+32)", 1);
        send_and_check(4'sd3, "Positive diff +3 (+48)", 1);
        send_and_check(4'sd1, "Positive diff +1 (+16)", 1);

        // Test Set 3: Negative differential values (-1, -2, -3, -4)
        send_and_check(-4'sd1, "Negative diff -1 (-16)", 1);
        send_and_check(-4'sd2, "Negative diff -2 (-32)", 1);
        send_and_check(-4'sd3, "Negative diff -3 (-48)", 1);
        send_and_check(-4'sd4, "Negative diff -4 (-64)", 1);

        // Test Set 4: Maximum 4-bit signed code (+7)
        send_and_check(4'sd7, "Max positive code +7 (+112)", 1);

        // Test Set 5: Minimum 4-bit signed code (-8)
        send_and_check(-4'sd8, "Min negative code -8 (-128)", 1);

        // Test Set 6: Upper clipping at 255
        $display("--- Testing Upper Clipping at 255 ---");
        send_and_check(4'sd7, "Step up with +7", 1);
        send_and_check(4'sd7, "Step up with +7 again (clip to 255)", 1);
        send_and_check(4'sd3, "Further step up at 255 (should stay 255)", 1);
        send_and_check(4'sd7, "Max positive code at 255 (should stay 255)", 1);

        // Test Set 7: Lower clipping at 0
        $display("--- Testing Lower Clipping at 0 ---");
        send_and_check(-4'sd8, "Step down with -8 from 255", 1);
        send_and_check(-4'sd8, "Step down with -8 again (clip to 0)", 1);
        send_and_check(-4'sd3, "Further step down at 0 (should stay 0)", 1);
        send_and_check(-4'sd8, "Min negative code at 0 (should stay 0)", 1);

        // Test Set 8: Valid and Invalid code cycles (Gaps of 1, 2, 4, 8)
        $display("--- Testing Valid and Invalid Code Cycles (Hold Verification) ---");
        send_and_check(4'sd4, "Gap test 1 idle cycle", 1);
        send_and_check(4'sd2, "Gap test 2 idle cycles", 2);
        send_and_check(-4'sd1, "Gap test 4 idle cycles", 4);
        send_and_check(4'sd3, "Gap test 8 idle cycles", 8);

        // Test Set 9: Consecutive valid transfers (Back-to-back streaming)
        $display("--- Testing Consecutive Valid Transfers ---");
        for (k=-8; k<=7; k=k+1) begin
            test_id=test_id+1;
            total_tests=total_tests+1;
            compute_golden_decoder(k[3:0], exp_r);

            @(negedge clk);
            code_in<=k[3:0];
            code_valid<=1'b1;

            @(posedge clk);
            #1;
            if (recon_vld!==1'b1) begin
                $display("[FAIL] Test %0d (Streaming): Expected valid=1", test_id);
                fail_count=fail_count+1;
            end else if (recon_out!==exp_r) begin
                $display("[FAIL] Test %0d (Streaming): Code=%0d Pred=%0d | Exp=%0d | Got=%0d",
                         test_id, k, gold_predictor, exp_r, recon_out);
                fail_count=fail_count+1;
            end else begin
                pass_count=pass_count+1;
            end
            gold_predictor=exp_r;
        end

        @(negedge clk);
        code_valid<=1'b0;
        @(posedge clk);
        #1;

        // Test Set 10: Mid-operation Reset Test
        $display("--- Testing Mid-operation Reset ---");
        @(negedge clk);
        rst<=1'b1;
        gold_predictor=8'd128;
        @(posedge clk);
        #1;
        total_tests=total_tests+1;
        if (recon_out!==8'd128 || recon_vld!==1'b0) begin
            $display("[FAIL] Mid-operation reset failed: recon=%0d", recon_out);
            fail_count=fail_count+1;
        end else begin
            $display("[PASS] Mid-operation reset verified successfully");
            pass_count=pass_count+1;
        end

        @(negedge clk);
        rst<=1'b0;
        @(posedge clk);
        #1;
        send_and_check(4'sd1, "Post-reset operation resume", 2);

        // Final Scoreboard Summary
        repeat (5) @(posedge clk);
        $display("================================================================");
        $display("DPCM DECODER VERIFICATION SUMMARY");
        $display("Total Tests Evaluated : %0d", total_tests);
        $display("Tests Passed          : %0d", pass_count);
        $display("Tests Failed          : %0d", fail_count);
        if (fail_count==0) begin
            $display("RESULT: ALL DPCM DECODER TESTS PASSED SUCCESSFULLY");
        end else begin
            $display("RESULT: DPCM DECODER VERIFICATION FAILED (%0d errors)", fail_count);
        end
        $display("================================================================");

        $finish;
    end

endmodule
