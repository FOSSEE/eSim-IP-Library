`timescale 1ns/1ps

// =============================================================================
// Testbench: dpcm_encoder_tb
// Description: Comprehensive verification of DPCM Encoder module
//              - Reset behaviour
//              - Zero input, maximum input (255), mid-scale input (128)
//              - Constant, increasing, and decreasing sample sequences
//              - Positive and negative prediction errors
//              - Quantizer saturation (+7 and -8 limits)
//              - Invalid input cycles (idle gaps & hold verification)
//              - Consecutive back-to-back valid transfers
//              - Mid-operation reset recovery
// =============================================================================

module dpcm_encoder_tb;

    localparam CLK_PERIOD=10; // 100 MHz clock

    // DUT Signals
    reg clk;
    reg rst;
    reg sample_valid;
    reg [7:0] sample_in;
    wire [3:0] code_out;
    wire code_valid;
    wire [7:0] recon_out;
    wire recon_vld;

    // Scoreboard tracking variables
    integer test_id;
    integer pass_count;
    integer fail_count;
    integer total_tests;

    // Golden model state
    reg [7:0] gold_predictor;
    reg signed [3:0] gold_code;
    reg [7:0] gold_recon;
    reg [7:0] last_code_out;
    reg [7:0] last_recon_out;

    // Instantiate DUT
    dpcm_encoder #(
        .INITIAL_PREDICTOR(8'd128),
        .QUANT_STEP(16)
    ) dut (
        .clk(clk),
        .rst(rst),
        .sample_valid(sample_valid),
        .sample_in(sample_in),
        .code_out(code_out),
        .code_valid(code_valid),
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
            $dumpfile("waveforms/dpcm_encoder.vcd");
        end
        $dumpvars(0, dpcm_encoder_tb);
    end

    // -------------------------------------------------------------------------
    // Golden reference calculation function
    // -------------------------------------------------------------------------
    task compute_golden_step;
        input [7:0] in_sample;
        output signed [3:0] exp_code;
        output [7:0] exp_recon;
        reg signed [9:0] g_error;
        reg signed [9:0] g_div16;
        reg signed [3:0] g_quant;
        reg signed [9:0] g_scaled;
        reg signed [9:0] g_unclamped;
        begin
            g_error=$signed({2'b00, in_sample})-$signed({2'b00, gold_predictor});
            g_div16=g_error>>>4;
            if (g_div16>10'sd7)
                g_quant=4'sd7;
            else if (g_div16<-10'sd8)
                g_quant=-4'sd8;
            else
                g_quant=g_div16[3:0];

            g_scaled={{6{g_quant[3]}}, g_quant}<<<4;
            g_unclamped=$signed({2'b00, gold_predictor})+g_scaled;

            if (g_unclamped<10'sd0)
                exp_recon=8'd0;
            else if (g_unclamped>10'sd255)
                exp_recon=8'd255;
            else
                exp_recon=g_unclamped[7:0];

            exp_code=g_quant;
        end
    endtask

    // -------------------------------------------------------------------------
    // Task: Apply sample and verify registered output on the next cycle
    // -------------------------------------------------------------------------
    task send_and_check;
        input [7:0] sample_val;
        input [8*80-1:0] test_desc;
        input integer idle_cycles;
        reg signed [3:0] expected_code;
        reg [7:0] expected_recon;
        integer i;
        begin
            test_id=test_id+1;
            total_tests=total_tests+1;

            // Compute expected golden output
            compute_golden_step(sample_val, expected_code, expected_recon);

            // Drive inputs synchronously on negative edge
            @(negedge clk);
            sample_in<=sample_val;
            sample_valid<=1'b1;

            // Clock edge where DUT registers the sample
            @(posedge clk);
            #1; // Sample output after clock edge

            // Output is ready on this clock cycle (1-cycle latency)
            if (code_valid!==1'b1 || recon_vld!==1'b1) begin
                $display("[FAIL] Test %0d (%0s): Expected valid=1, got code_valid=%b, recon_vld=%b at time %0t",
                         test_id, test_desc, code_valid, recon_vld, $time);
                fail_count=fail_count+1;
            end else if ($signed(code_out)!==expected_code || recon_out!==expected_recon) begin
                $display("[FAIL] Test %0d (%0s): Input=%0d, Pred=%0d | Exp Code=%0d Recon=%0d | Got Code=%0d Recon=%0d at time %0t",
                         test_id, test_desc, sample_val, gold_predictor, expected_code, expected_recon,
                         $signed(code_out), recon_out, $time);
                fail_count=fail_count+1;
            end else begin
                $display("[PASS] Test %0d (%0s): Input=%0d, Pred=%0d -> Code=%0d, Recon=%0d",
                         test_id, test_desc, sample_val, gold_predictor, $signed(code_out), recon_out);
                pass_count=pass_count+1;
            end

            // Update golden predictor and saved outputs
            gold_predictor=expected_recon;
            last_code_out=code_out;
            last_recon_out=recon_out;

            // Deassert valid
            @(negedge clk);
            sample_valid<=1'b0;

            // Check hold behavior during idle cycles
            for (i=0; i<idle_cycles; i=i+1) begin
                @(posedge clk);
                #1;
                total_tests=total_tests+1;
                if (code_valid!==1'b0 || recon_vld!==1'b0) begin
                    $display("[FAIL] Test %0d idle cycle %0d: Expected valid=0, got code_valid=%b, recon_vld=%b",
                             test_id, i, code_valid, recon_vld);
                    fail_count=fail_count+1;
                end else if (code_out!==last_code_out || recon_out!==last_recon_out) begin
                    $display("[FAIL] Test %0d idle cycle %0d: Output changed while valid=0!", test_id, i);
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
    reg signed [3:0] exp_c;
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
        sample_valid=1'b0;
        sample_in=8'd0;
        gold_predictor=8'd128;

        $display("================================================================");
        $display("Starting DPCM Encoder Verification");
        $display("================================================================");

        // Reset sequence (asserted for 3 cycles)
        repeat (3) @(posedge clk);
        #1;

        // Check reset state
        total_tests=total_tests+1;
        if (code_valid!==1'b0 || recon_vld!==1'b0 || recon_out!==8'd128) begin
            $display("[FAIL] Reset state incorrect: recon=%0d (exp 128), valid=%b/%b",
                     recon_out, code_valid, recon_vld);
            fail_count=fail_count+1;
        end else begin
            $display("[PASS] Reset state verified: recon=128, code_valid=0, recon_vld=0");
            pass_count=pass_count+1;
        end

        @(negedge clk);
        rst<=1'b0;
        @(posedge clk);
        #1;

        // Test Set 1: Mid-scale input (128) -> Error = 0
        send_and_check(8'd128, "Mid-scale input (error=0)", 1);

        // Test Set 2: Constant input sequence
        send_and_check(8'd128, "Constant 128 sample 1", 0);
        send_and_check(8'd128, "Constant 128 sample 2", 1);
        send_and_check(8'd128, "Constant 128 sample 3", 2);

        // Test Set 3: Positive prediction errors within linear range
        send_and_check(8'd144, "Positive error +16 (code=+1)", 1);
        send_and_check(8'd176, "Positive error +32 (code=+2)", 1);
        send_and_check(8'd224, "Positive error +48 (code=+3)", 1);

        // Test Set 4: Negative prediction errors within linear range
        send_and_check(8'd192, "Negative error -32 (code=-2)", 1);
        send_and_check(8'd160, "Negative error -32 (code=-2)", 1);
        send_and_check(8'd128, "Negative error -32 (code=-2)", 1);

        // Test Set 5: Quantizer Positive Saturation (+7 maximum)
        send_and_check(8'd255, "Positive quantizer sat test 1", 1);
        send_and_check(8'd255, "Positive quantizer near top", 1);

        // Test Set 6: Quantizer Negative Saturation (-8 minimum)
        send_and_check(8'd0, "Negative quantizer sat test 1", 1);
        send_and_check(8'd0, "Negative tracking toward 0", 1);
        send_and_check(8'd0, "Zero input at zero predictor", 1);

        // Test Set 7: Increasing Ramp Sequence (0 to 255 in steps of 16)
        $display("--- Testing Increasing Ramp Sequence ---");
        for (k=0; k<=255; k=k+16) begin
            send_and_check(k[7:0], "Increasing ramp step", 1);
        end

        // Test Set 8: Decreasing Ramp Sequence (255 down to 0 in steps of 16)
        $display("--- Testing Decreasing Ramp Sequence ---");
        for (k=255; k>=0; k=k-16) begin
            send_and_check(k[7:0], "Decreasing ramp step", 1);
        end

        // Test Set 9: Invalid Input Cycles (Gaps of 1, 2, 4, 8 cycles)
        $display("--- Testing Variable Gap Invalid Input Cycles ---");
        send_and_check(8'd100, "Gap test 1 idle", 1);
        send_and_check(8'd150, "Gap test 2 idle", 2);
        send_and_check(8'd80, "Gap test 4 idle", 4);
        send_and_check(8'd200, "Gap test 8 idle", 8);

        // Test Set 10: Consecutive Valid Samples (Back-to-back stream)
        $display("--- Testing Consecutive Valid Samples (Back-to-back streaming) ---");
        for (k=50; k<=220; k=k+10) begin
            test_id=test_id+1;
            total_tests=total_tests+1;
            compute_golden_step(k[7:0], exp_c, exp_r);

            @(negedge clk);
            sample_in<=k[7:0];
            sample_valid<=1'b1;

            @(posedge clk);
            #1;
            if (code_valid!==1'b1 || recon_vld!==1'b1) begin
                $display("[FAIL] Test %0d (Consecutive): Expected valid=1", test_id);
                fail_count=fail_count+1;
            end else if ($signed(code_out)!==exp_c || recon_out!==exp_r) begin
                $display("[FAIL] Test %0d (Consecutive): In=%0d Pred=%0d | Exp C=%0d R=%0d | Got C=%0d R=%0d",
                         test_id, k, gold_predictor, exp_c, exp_r, $signed(code_out), recon_out);
                fail_count=fail_count+1;
            end else begin
                pass_count=pass_count+1;
            end
            gold_predictor=exp_r;
        end

        @(negedge clk);
        sample_valid<=1'b0;
        @(posedge clk);
        #1;

        // Test Set 11: Mid-operation Reset Test
        $display("--- Testing Mid-operation Reset ---");
        @(negedge clk);
        rst<=1'b1;
        gold_predictor=8'd128;
        @(posedge clk);
        #1;
        total_tests=total_tests+1;
        if (recon_out!==8'd128 || code_valid!==1'b0 || recon_vld!==1'b0) begin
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
        send_and_check(8'd144, "Post-reset operation resume", 2);

        // Final Scoreboard Summary
        repeat (5) @(posedge clk);
        $display("================================================================");
        $display("DPCM ENCODER VERIFICATION SUMMARY");
        $display("Total Tests Evaluated : %0d", total_tests);
        $display("Tests Passed          : %0d", pass_count);
        $display("Tests Failed          : %0d", fail_count);
        if (fail_count==0) begin
            $display("RESULT: ALL DPCM ENCODER TESTS PASSED SUCCESSFULLY");
        end else begin
            $display("RESULT: DPCM ENCODER VERIFICATION FAILED (%0d errors)", fail_count);
        end
        $display("================================================================");

        $finish;
    end

endmodule

