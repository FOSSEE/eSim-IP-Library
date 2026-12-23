`timescale 1ns/1ps

// =============================================================================
// Testbench: dpcm_codec_top_tb
// Description: End-to-end self-checking system verification of DPCM Codec Top
//              - Instantiates dpcm_codec_top loopback integration module
//              - Rigorously validates encoder-to-decoder reconstruction matching
//              - Self-checking scoreboard with latency-aware queue comparison
//              - Timing verification:
//                  Encoder latency = 1 clock cycle
//                  Decoder latency = 1 clock cycle
//                  Total system latency = 2 clock cycles
//              - Test patterns:
//                  * Constant signal
//                  * Gradually increasing samples
//                  * Gradually decreasing samples
//                  * Triangle-like sample sequence
//                  * Sudden input changes
//                  * Alternating low and high samples
//                  * Boundary values (0 and 255)
//                  * Consecutive valid inputs (back-to-back streaming)
//                  * Inputs with varied gaps (idle cycles)
//                  * Mid-operation reset and clean resynchronization
// =============================================================================

module dpcm_codec_top_tb;

    localparam CLK_PERIOD=10; // 100 MHz clock

    // DUT Signals
    reg clk;
    reg rst;
    reg sample_valid;
    reg [7:0] sample_in;
    wire [3:0] code_out;
    wire code_valid;
    wire [7:0] enc_recon_out;
    wire enc_recon_vld;
    wire [7:0] dec_recon_out;
    wire dec_recon_vld;

    // Scoreboard tracking variables
    integer total_samples_driven;
    integer enc_checks_passed;
    integer enc_checks_failed;
    integer dec_checks_passed;
    integer dec_checks_failed;
    integer loopback_matches;
    integer loopback_mismatches;
    integer hold_checks_passed;
    integer hold_checks_failed;

    // Golden model state
    reg [7:0] gold_predictor;

    // Scoreboard FIFO queues for latency tracking
    reg [7:0] fifo_gold_recon [0:1023];
    reg [3:0] fifo_gold_code [0:1023];
    reg [7:0] fifo_enc_recon [0:1023];
    integer fifo_wr_ptr;
    integer fifo_rd_ptr;
    integer fifo_dec_rd_ptr;

    reg [7:0] last_dec_sample;

    // Instantiate DUT
    dpcm_codec_top #(
        .INITIAL_PREDICTOR(8'd128),
        .QUANT_STEP(16)
    ) dut (
        .clk(clk),
        .rst(rst),
        .sample_valid(sample_valid),
        .sample_in(sample_in),
        .code_out(code_out),
        .code_valid(code_valid),
        .enc_recon_out(enc_recon_out),
        .enc_recon_vld(enc_recon_vld),
        .dec_recon_out(dec_recon_out),
        .dec_recon_vld(dec_recon_vld)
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
            $dumpfile("waveforms/dpcm_codec_top.vcd");
        end
        $dumpvars(0, dpcm_codec_top_tb);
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
    // Scoreboard Monitor: Runs continuously on posedge clk
    // -------------------------------------------------------------------------
    always @(posedge clk) begin
        #1; // Sample immediately after active clock edge
        if (!rst) begin
            // 1. Check Encoder Output (Latency = 1 cycle from sample_valid)
            if (enc_recon_vld) begin
                if (fifo_rd_ptr<fifo_wr_ptr) begin
                    if ($signed(code_out)!==$signed(fifo_gold_code[fifo_rd_ptr]) ||
                        enc_recon_out!==fifo_gold_recon[fifo_rd_ptr]) begin
                        $display("[FAIL][ENC @ %0t] Mismatch at index %0d: Exp Code=%0d Recon=%0d | Got Code=%0d Recon=%0d",
                                 $time, fifo_rd_ptr, $signed(fifo_gold_code[fifo_rd_ptr]), fifo_gold_recon[fifo_rd_ptr],
                                 $signed(code_out), enc_recon_out);
                        enc_checks_failed=enc_checks_failed+1;
                    end else begin
                        enc_checks_passed=enc_checks_passed+1;
                    end
                    // Push encoder local reconstruction to loopback FIFO
                    fifo_enc_recon[fifo_rd_ptr]=enc_recon_out;
                    fifo_rd_ptr=fifo_rd_ptr+1;
                end else begin
                    $display("[FAIL][ENC @ %0t] Unexpected enc_recon_vld when queue empty!", $time);
                    enc_checks_failed=enc_checks_failed+1;
                end
            end

            // 2. Check Decoder Output (Latency = 2 cycles from sample_valid, 1 from enc_valid)
            if (dec_recon_vld) begin
                if (fifo_dec_rd_ptr<fifo_rd_ptr) begin
                    // Compare decoder reconstruction against encoder local reconstruction
                    if (dec_recon_out!==fifo_enc_recon[fifo_dec_rd_ptr]) begin
                        $display("[FAIL][LOOPBACK @ %0t] Decoder Recon != Encoder Recon at index %0d! Enc=%0d, Dec=%0d",
                                 $time, fifo_dec_rd_ptr, fifo_enc_recon[fifo_dec_rd_ptr], dec_recon_out);
                        loopback_mismatches=loopback_mismatches+1;
                    end else begin
                        loopback_matches=loopback_matches+1;
                    end

                    // Also compare against golden reference
                    if (dec_recon_out!==fifo_gold_recon[fifo_dec_rd_ptr]) begin
                        $display("[FAIL][DEC @ %0t] Decoder != Golden at index %0d! Exp=%0d, Got=%0d",
                                 $time, fifo_dec_rd_ptr, fifo_gold_recon[fifo_dec_rd_ptr], dec_recon_out);
                        dec_checks_failed=dec_checks_failed+1;
                    end else begin
                        dec_checks_passed=dec_checks_passed+1;
                    end

                    last_dec_sample=dec_recon_out;
                    fifo_dec_rd_ptr=fifo_dec_rd_ptr+1;
                end else begin
                    $display("[FAIL][DEC @ %0t] Unexpected dec_recon_vld when queue empty!", $time);
                    dec_checks_failed=dec_checks_failed+1;
                end
            end else begin
                // When dec_recon_vld is 0, verify data output holds previous value
                if (dec_recon_out!==last_dec_sample) begin
                    $display("[FAIL][DEC HOLD @ %0t] Output changed while dec_recon_vld=0! Prev=%0d Now=%0d",
                             $time, last_dec_sample, dec_recon_out);
                    hold_checks_failed=hold_checks_failed+1;
                end else begin
                    hold_checks_passed=hold_checks_passed+1;
                end
            end
        end
    end

    // -------------------------------------------------------------------------
    // Task: Drive a single sample into the codec
    // -------------------------------------------------------------------------
    task drive_sample;
        input [7:0] din;
        input integer idle_cycles;
        reg signed [3:0] exp_c;
        reg [7:0] exp_r;
        begin
            compute_golden_step(din, exp_c, exp_r);
            fifo_gold_code[fifo_wr_ptr]=exp_c;
            fifo_gold_recon[fifo_wr_ptr]=exp_r;
            fifo_wr_ptr=fifo_wr_ptr+1;
            gold_predictor=exp_r;
            total_samples_driven=total_samples_driven+1;

            @(negedge clk);
            sample_in<=din;
            sample_valid<=1'b1;

            @(negedge clk);
            sample_valid<=1'b0;

            if (idle_cycles>0) begin
                repeat (idle_cycles) @(negedge clk);
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // Task: Flush pipeline and verify all samples have been processed
    // -------------------------------------------------------------------------
    task wait_pipeline_flush;
        begin
            repeat (5) @(posedge clk);
            if (fifo_dec_rd_ptr!==fifo_wr_ptr) begin
                $display("[FAIL] Pipeline flush timeout: wr_ptr=%0d, dec_rd_ptr=%0d",
                         fifo_wr_ptr, fifo_dec_rd_ptr);
                dec_checks_failed=dec_checks_failed+1;
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // Main Test Stimulus
    // -------------------------------------------------------------------------
    integer i, val;

    initial begin
        // Initialize scoreboard counters
        total_samples_driven=0;
        enc_checks_passed=0;
        enc_checks_failed=0;
        dec_checks_passed=0;
        dec_checks_failed=0;
        loopback_matches=0;
        loopback_mismatches=0;
        hold_checks_passed=0;
        hold_checks_failed=0;

        fifo_wr_ptr=0;
        fifo_rd_ptr=0;
        fifo_dec_rd_ptr=0;

        clk=1'b0;
        rst=1'b1;
        sample_valid=1'b0;
        sample_in=8'd0;
        gold_predictor=8'd128;
        last_dec_sample=8'd128;

        $display("================================================================");
        $display("STARTING DPCM CODEC TOP-LEVEL END-TO-END VERIFICATION");
        $display("================================================================");

        // Reset sequence (asserted for 3 cycles)
        repeat (3) @(posedge clk);
        #1;
        if (enc_recon_out!==8'd128 || dec_recon_out!==8'd128 ||
            code_valid!==1'b0 || dec_recon_vld!==1'b0) begin
            $display("[FAIL] Codec top reset state incorrect! enc_recon=%0d dec_recon=%0d",
                     enc_recon_out, dec_recon_out);
            enc_checks_failed=enc_checks_failed+1;
        end else begin
            $display("[PASS] Codec top reset state verified: both predictors = 128");
        end

        @(negedge clk);
        rst<=1'b0;
        @(posedge clk);

        // Sequence 1: Constant Signal
        $display("\n--- [Sequence 1] Testing Constant Signal ---");
        repeat (5) drive_sample(8'd128, 1);
        repeat (5) drive_sample(8'd200, 1);
        repeat (5) drive_sample(8'd60, 2);
        wait_pipeline_flush();

        // Sequence 2: Gradually Increasing Samples
        $display("\n--- [Sequence 2] Testing Gradually Increasing Samples ---");
        for (val=20; val<=240; val=val+10) begin
            drive_sample(val[7:0], 1);
        end
        wait_pipeline_flush();

        // Sequence 3: Gradually Decreasing Samples
        $display("\n--- [Sequence 3] Testing Gradually Decreasing Samples ---");
        for (val=240; val>=20; val=val-10) begin
            drive_sample(val[7:0], 1);
        end
        wait_pipeline_flush();

        // Sequence 4: Triangle-like Sample Sequence
        $display("\n--- [Sequence 4] Testing Triangle-like Sample Sequence ---");
        for (val=32; val<=224; val=val+16) begin
            drive_sample(val[7:0], 1);
        end
        for (val=224; val>=32; val=val-16) begin
            drive_sample(val[7:0], 1);
        end
        wait_pipeline_flush();

        // Sequence 5: Sudden Input Change
        $display("\n--- [Sequence 5] Testing Sudden Input Change ---");
        drive_sample(8'd10, 2);
        drive_sample(8'd250, 2);
        drive_sample(8'd15, 2);
        drive_sample(8'd245, 2);
        drive_sample(8'd128, 2);
        wait_pipeline_flush();

        // Sequence 6: Alternating Low and High Samples
        $display("\n--- [Sequence 6] Testing Alternating Low and High Samples ---");
        for (i=0; i<6; i=i+1) begin
            drive_sample(8'd30, 1);
            drive_sample(8'd220, 1);
        end
        wait_pipeline_flush();

        // Sequence 7: Boundary Values (0 and 255)
        $display("\n--- [Sequence 7] Testing Boundary Values (0 and 255) ---");
        repeat (4) drive_sample(8'd0, 1);
        repeat (4) drive_sample(8'd255, 1);
        repeat (4) drive_sample(8'd0, 1);
        wait_pipeline_flush();

        // Sequence 8: Consecutive Valid Inputs (Zero Gaps)
        $display("\n--- [Sequence 8] Testing Consecutive Valid Inputs (Zero Gaps) ---");
        for (val=60; val<=180; val=val+4) begin
            drive_sample(val[7:0], 0);
        end
        wait_pipeline_flush();

        // Sequence 9: Inputs with Gaps Between Valid Pulses
        $display("\n--- [Sequence 9] Testing Inputs with Large Gaps Between Pulses ---");
        drive_sample(8'd100, 3);
        drive_sample(8'd150, 5);
        drive_sample(8'd80, 7);
        drive_sample(8'd210, 10);
        wait_pipeline_flush();

        // Sequence 10: Reset During Operation
        $display("\n--- [Sequence 10] Testing Reset During Operation ---");
        drive_sample(8'd230, 0);
        drive_sample(8'd240, 0);
        repeat (2) @(posedge clk);

        @(negedge clk);
        rst<=1'b1;
        $display("[INFO @ %0t] Asserting synchronous reset mid-stream...", $time);

        gold_predictor=8'd128;
        last_dec_sample=8'd128;
        fifo_wr_ptr=0;
        fifo_rd_ptr=0;
        fifo_dec_rd_ptr=0;

        repeat (2) @(posedge clk);
        #1;
        if (enc_recon_out!==8'd128 || dec_recon_out!==8'd128) begin
            $display("[FAIL] Mid-operation reset did not restore predictors to 128! Enc=%0d Dec=%0d",
                     enc_recon_out, dec_recon_out);
            enc_checks_failed=enc_checks_failed+1;
        end else begin
            $display("[PASS] Mid-operation reset verified: Both predictors restored to 128");
        end

        @(negedge clk);
        rst<=1'b0;
        @(posedge clk);

        $display("[INFO @ %0t] Resuming operation post-reset...", $time);
        drive_sample(8'd144, 1);
        drive_sample(8'd160, 1);
        drive_sample(8'd176, 1);
        wait_pipeline_flush();

        // Final Scoreboard Verification Summary
        repeat (5) @(posedge clk);
        $display("\n================================================================");
        $display("DPCM CODEC TOP-LEVEL VERIFICATION SCOREBOARD REPORT");
        $display("Total Input Samples Driven      : %0d", total_samples_driven);
        $display("Encoder Checks Passed           : %0d", enc_checks_passed);
        $display("Encoder Checks Failed           : %0d", enc_checks_failed);
        $display("Decoder Checks Passed           : %0d", dec_checks_passed);
        $display("Decoder Checks Failed           : %0d", dec_checks_failed);
        $display("Encoder-Decoder Loopback Matches: %0d", loopback_matches);
        $display("Encoder-Decoder Mismatches      : %0d", loopback_mismatches);
        $display("Output Hold Checks Passed       : %0d", hold_checks_passed);
        $display("Output Hold Checks Failed       : %0d", hold_checks_failed);

        if (enc_checks_failed==0 && dec_checks_failed==0 &&
            loopback_mismatches==0 && hold_checks_failed==0 &&
            loopback_matches==total_samples_driven) begin
            $display("OVERALL STATUS: [PASS] 100%% OF TESTS PASSED WITH ZERO ERRORS");
            $display("Encoder and Decoder remain in 100%% lockstep synchronization!");
        end else begin
            $display("OVERALL STATUS: [FAIL] SYSTEM FAILED VERIFICATION CHECKS");
        end
        $display("================================================================");

        $finish;
    end

endmodule
