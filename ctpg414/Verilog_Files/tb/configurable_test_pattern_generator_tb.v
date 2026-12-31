//------------------------------------------------------------------------------
// Testbench   : configurable_test_pattern_generator_tb
// Description : Self-checking Verilog-2001 testbench for
//               configurable_test_pattern_generator.
//               Supports parameter overrides for DATA_WIDTH (8, 16, 32, 64)
//               and custom patterns (CUSTOM_PATTERN_4, CUSTOM_PATTERN_5).
//------------------------------------------------------------------------------

`timescale 1ns / 1ps

module configurable_test_pattern_generator_tb;

    //--------------------------------------------------------------------------
    // Configurable test parameters (override via simulator parameter flags)
    //--------------------------------------------------------------------------
    parameter DATA_WIDTH=16;
    parameter [63:0] CUSTOM_PATTERN_4=64'h0246024602460246;
    parameter [63:0] CUSTOM_PATTERN_5=64'h1357135713571357;

    localparam CLK_PERIOD=10;
    localparam WATCHDOG_LIMIT=50;

    //--------------------------------------------------------------------------
    // Testbench signals
    //--------------------------------------------------------------------------
    reg clk;
    reg reset;
    reg start;
    reg case_done;

    wire [DATA_WIDTH-1:0] data_out;
    wire [2:0] pattern_id;
    wire data_valid;
    wire busy;
    wire all_done;

    integer error_count;
    integer phase_errors;
    integer idx;
    reg [8*256-1:0] vcd_filename;

    //--------------------------------------------------------------------------
    // Device Under Test (DUT)
    // By default only DATA_WIDTH is overridden so the RTL's built-in defaults
    // for CUSTOM_PATTERN_4 and CUSTOM_PATTERN_5 are verified directly.
    // Define OVERRIDE_CUSTOM_PATTERNS to verify custom parameter overrides.
    //--------------------------------------------------------------------------
`ifdef OVERRIDE_CUSTOM_PATTERNS
    configurable_test_pattern_generator #(
        .DATA_WIDTH(DATA_WIDTH),
        .CUSTOM_PATTERN_4(CUSTOM_PATTERN_4),
        .CUSTOM_PATTERN_5(CUSTOM_PATTERN_5)
    ) dut(
`else
    configurable_test_pattern_generator #(
        .DATA_WIDTH(DATA_WIDTH)
    ) dut(
`endif
        .clk(clk),
        .reset(reset),
        .start(start),
        .case_done(case_done),
        .data_out(data_out),
        .pattern_id(pattern_id),
        .data_valid(data_valid),
        .busy(busy),
        .all_done(all_done)
    );

    //--------------------------------------------------------------------------
    // Clock generation (100 MHz nominal, period = 10 ns)
    //--------------------------------------------------------------------------
    initial begin
        clk=1'b0;
        forever #(CLK_PERIOD/2) clk=~clk;
    end

    //--------------------------------------------------------------------------
    // Waveform dump configuration
    //--------------------------------------------------------------------------
    initial begin
        if (!$value$plusargs("VCD_FILE=%s", vcd_filename)) begin
            vcd_filename="waveforms/configurable_test_pattern_generator_tb.vcd";
        end
        $dumpfile(vcd_filename);
        $dumpvars(0, configurable_test_pattern_generator_tb);
    end

    //--------------------------------------------------------------------------
    // Global simulation timeout safeguard
    //--------------------------------------------------------------------------
    initial begin
        #100000;
        $display("FAIL [TIMEOUT] Simulation exceeded maximum expected time.");
        error_count=error_count+1;
        $finish;
    end

    //--------------------------------------------------------------------------
    // Independent reference model for expected patterns
    // Computes expected values without reading DUT outputs.
    //--------------------------------------------------------------------------
    function [DATA_WIDTH-1:0] expected_pattern;
        input [2:0] pid;
        reg [63:0] full_vec;
        begin
            case (pid)
                3'd0: full_vec=64'h0000000000000000;
                3'd1: full_vec=64'hFFFFFFFFFFFFFFFF;
                3'd2: begin
                    if (DATA_WIDTH==8) full_vec={56'd0, 8'hAA};
                    else if (DATA_WIDTH==16) full_vec={48'd0, 16'hAAAA};
                    else if (DATA_WIDTH==32) full_vec={32'd0, 32'hAAAAAAAA};
                    else full_vec=64'hAAAAAAAAAAAAAAAA;
                end
                3'd3: begin
                    if (CUSTOM_PATTERN_4==64'h0246024602460246) begin
                        if (DATA_WIDTH==8) full_vec={56'd0, 8'h46};
                        else if (DATA_WIDTH==16) full_vec={48'd0, 16'h0246};
                        else if (DATA_WIDTH==32) full_vec={32'd0, 32'h02460246};
                        else full_vec=64'h0246024602460246;
                    end else begin
                        full_vec=CUSTOM_PATTERN_4;
                    end
                end
                3'd4: begin
                    if (CUSTOM_PATTERN_5==64'h1357135713571357) begin
                        if (DATA_WIDTH==8) full_vec={56'd0, 8'h57};
                        else if (DATA_WIDTH==16) full_vec={48'd0, 16'h1357};
                        else if (DATA_WIDTH==32) full_vec={32'd0, 32'h13571357};
                        else full_vec=64'h1357135713571357;
                    end else begin
                        full_vec=CUSTOM_PATTERN_5;
                    end
                end
                default: full_vec=64'h0000000000000000;
            endcase
            expected_pattern=full_vec[DATA_WIDTH-1:0];
        end
    endfunction

    //--------------------------------------------------------------------------
    // Verification helper tasks
    //--------------------------------------------------------------------------
    task report_error;
        input [8*96-1:0] context_msg;
        begin
            $display("  ERROR [%0t ns] %0s | busy=%b data_valid=%b all_done=%b id=%0d data=0x%0h",
                     $time, context_msg, busy, data_valid, all_done, pattern_id, data_out);
            error_count=error_count+1;
            phase_errors=phase_errors+1;
        end
    endtask

    task check_outputs;
        input exp_busy;
        input exp_valid;
        input exp_all_done;
        input [2:0] exp_pid;
        input [DATA_WIDTH-1:0] exp_data;
        input [8*96-1:0] context_msg;
        begin
            if (busy!==exp_busy) begin
                $display("  MISMATCH busy (%0s): got %b, expected %b",
                         context_msg, busy, exp_busy);
                report_error(context_msg);
            end
            if (data_valid!==exp_valid) begin
                $display("  MISMATCH data_valid (%0s): got %b, expected %b",
                         context_msg, data_valid, exp_valid);
                report_error(context_msg);
            end
            if (all_done!==exp_all_done) begin
                $display("  MISMATCH all_done (%0s): got %b, expected %b",
                         context_msg, all_done, exp_all_done);
                report_error(context_msg);
            end
            if (pattern_id!==exp_pid) begin
                $display("  MISMATCH pattern_id (%0s): got %0d, expected %0d",
                         context_msg, pattern_id, exp_pid);
                report_error(context_msg);
            end
            if (data_out!==exp_data) begin
                $display("  MISMATCH data_out (%0s): got 0x%0h, expected 0x%0h",
                         context_msg, data_out, exp_data);
                report_error(context_msg);
            end
        end
    endtask

    task begin_test;
        input [8*96-1:0] test_name;
        begin
            phase_errors=0;
            $display("[TEST] %0s", test_name);
        end
    endtask

    task end_test;
        input [8*96-1:0] test_name;
        begin
            if (phase_errors==0) begin
                $display("  -> PASS: %0s", test_name);
            end else begin
                $display("  -> FAIL: %0s (%0d errors)", test_name, phase_errors);
            end
        end
    endtask

    task apply_sync_reset;
        input integer cycles;
        integer c;
        begin
            @(negedge clk);
            reset=1'b1;
            start=1'b0;
            case_done=1'b0;
            for (c=0;c<cycles;c=c+1) begin
                @(posedge clk);
                #1;
                check_outputs(1'b0, 1'b0, 1'b0, 3'd0, {DATA_WIDTH{1'b0}}, "during sync reset");
            end
            @(negedge clk);
            reset=1'b0;
        end
    endtask

    task pulse_start_and_check;
        begin
            @(negedge clk);
            start=1'b1;
            @(posedge clk);
            #1;
            check_outputs(1'b1, 1'b1, 1'b0, 3'd0, expected_pattern(3'd0), "start accepted");
            @(negedge clk);
            start=1'b0;
        end
    endtask

    task wait_for_valid_watchdog;
        integer w;
        reg found;
        begin
            found=1'b0;
            for (w=0;w<WATCHDOG_LIMIT;w=w+1) begin
                if (data_valid===1'b1) begin
                    found=1'b1;
                    w=WATCHDOG_LIMIT;
                end else begin
                    @(posedge clk);
                    #1;
                end
            end
            if (!found) begin
                report_error("watchdog expired waiting for data_valid");
            end
        end
    endtask

    // Drives one full pattern processing + completion handshake cycle.
    // Expects data_valid=1 for exp_pid on entry (shortly after posedge clk).
    task run_pattern_handshake;
        input [2:0] exp_pid;
        input integer latency_cycles;
        input integer done_hold_cycles;
        input test_start_in_wait_done;
        input test_start_in_wait_release;
        integer c;
        integer h;
        reg [DATA_WIDTH-1:0] exp_vec;
        reg [DATA_WIDTH-1:0] next_vec;
        begin
            exp_vec=expected_pattern(exp_pid);
            next_vec=(exp_pid<3'd4)?expected_pattern(exp_pid+3'd1):exp_vec;

            wait_for_valid_watchdog;
            check_outputs(1'b1, 1'b1, 1'b0, exp_pid, exp_vec, "pattern active entry");
            $display("  [PATTERN %0d] data_out=0x%0h (expected 0x%0h)", exp_pid, data_out, exp_vec);

            // Emulate variable DUT processing latency while case_done remains 0.
            for (c=0;c<latency_cycles;c=c+1) begin
                if (test_start_in_wait_done&&(c==0)) begin
                    @(negedge clk);
                    start=1'b1;
                end else if (test_start_in_wait_done&&(c==1)) begin
                    @(negedge clk);
                    start=1'b0;
                end

                @(posedge clk);
                #1;
                check_outputs(1'b1, 1'b1, 1'b0, exp_pid, exp_vec, "waiting for case_done");
            end

            if (test_start_in_wait_done) begin
                @(negedge clk);
                start=1'b0;
            end

            // Assert case_done and verify single acceptance and stable hold.
            @(negedge clk);
            case_done=1'b1;

            for (h=0;h<done_hold_cycles;h=h+1) begin
                if (test_start_in_wait_release&&(h==1)) begin
                    @(negedge clk);
                    start=1'b1;
                end else if (test_start_in_wait_release&&(h==2)) begin
                    @(negedge clk);
                    start=1'b0;
                end

                @(posedge clk);
                #1;
                check_outputs(1'b1, 1'b0, 1'b0, exp_pid, exp_vec, "case_done sustained hold");
            end

            if (test_start_in_wait_release) begin
                @(negedge clk);
                start=1'b0;
            end

            // Release case_done and verify advancement or final completion.
            @(negedge clk);
            case_done=1'b0;
            @(posedge clk);
            #1;

            if (exp_pid<3'd4) begin
                check_outputs(1'b1, 1'b1, 1'b0, exp_pid+3'd1, next_vec,
                              "advanced after case_done release");
            end else begin
                check_outputs(1'b0, 1'b0, 1'b1, 3'd4, exp_vec,
                              "all_done after final handshake release");
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // Main verification sequence covering Tests 1 through 10
    //--------------------------------------------------------------------------
    initial begin
        error_count=0;
        phase_errors=0;
        reset=1'b0;
        start=1'b0;
        case_done=1'b0;

        $display("====================================================================");
        $display("Starting configurable_test_pattern_generator verification");
        $display("DATA_WIDTH=%0d, CUSTOM_PATTERN_4=0x%016h, CUSTOM_PATTERN_5=0x%016h",
                 DATA_WIDTH, CUSTOM_PATTERN_4, CUSTOM_PATTERN_5);
        $display("====================================================================");

        // Verify supported widths are tested
        if ((DATA_WIDTH!=8)&&(DATA_WIDTH!=16)&&
            (DATA_WIDTH!=32)&&(DATA_WIDTH!=64)) begin
            $display("FAIL: Unsupported DATA_WIDTH=%0d", DATA_WIDTH);
            error_count=error_count+1;
            $finish;
        end

        //----------------------------------------------------------------------
        // Test 1: Reset and idle (ignore case_done while idle)
        //----------------------------------------------------------------------
        begin_test("Test 1 - Reset and idle");
        apply_sync_reset(3);

        for (idx=0;idx<2;idx=idx+1) begin
            @(posedge clk);
            #1;
            check_outputs(1'b0, 1'b0, 1'b0, 3'd0, {DATA_WIDTH{1'b0}}, "idle after reset");
        end

        @(negedge clk);
        case_done=1'b1;
        for (idx=0;idx<3;idx=idx+1) begin
            @(posedge clk);
            #1;
            check_outputs(1'b0, 1'b0, 1'b0, 3'd0, {DATA_WIDTH{1'b0}}, "case_done while idle");
        end
        @(negedge clk);
        case_done=1'b0;
        end_test("Test 1 - Reset and idle");

        //----------------------------------------------------------------------
        // Test 2: Start sequence
        //----------------------------------------------------------------------
        begin_test("Test 2 - Start");
        pulse_start_and_check;
        end_test("Test 2 - Start");

        //----------------------------------------------------------------------
        // Tests 3, 4, 5, 6, 8, 9: Full 5-pattern handshake sequence
        // - Exact pattern order 0..4 (Test 3)
        // - Single acceptance & release gating (Test 4)
        // - Variable processing latencies: 2, 5, 3, 7, 4 cycles (Test 5)
        // - Sustained case_done: 1, 4, 2, 5, 3 cycles (Test 6)
        // - Start ignored while busy in WAIT_DONE & WAIT_RELEASE (Test 8)
        // - Final completion and all_done persistence (Test 9)
        //----------------------------------------------------------------------
        begin_test("Tests 3-6, 8-9 - Sequence, handshake, latency, sustained done, busy start, done");
        run_pattern_handshake(3'd0, 2, 1, 1'b0, 1'b0);
        run_pattern_handshake(3'd1, 5, 4, 1'b1, 1'b0);
        run_pattern_handshake(3'd2, 3, 2, 1'b0, 1'b0);
        run_pattern_handshake(3'd3, 7, 5, 1'b1, 1'b1);
        run_pattern_handshake(3'd4, 4, 3, 1'b0, 1'b0);

        // Verify all_done and final data_out remain stable across idle cycles
        // and ignore spurious case_done while done.
        for (idx=0;idx<2;idx=idx+1) begin
            @(posedge clk);
            #1;
            check_outputs(1'b0, 1'b0, 1'b1, 3'd4, expected_pattern(3'd4), "all_done persistence");
        end
        @(negedge clk);
        case_done=1'b1;
        for (idx=0;idx<2;idx=idx+1) begin
            @(posedge clk);
            #1;
            check_outputs(1'b0, 1'b0, 1'b1, 3'd4, expected_pattern(3'd4), "case_done while all_done");
        end
        @(negedge clk);
        case_done=1'b0;
        @(posedge clk);
        #1;
        check_outputs(1'b0, 1'b0, 1'b1, 3'd4, expected_pattern(3'd4), "all_done still asserted");
        end_test("Tests 3-6, 8-9 - Sequence, handshake, latency, sustained done, busy start, done");

        //----------------------------------------------------------------------
        // Test 10: Restart after completion (including coincident stale case_done)
        //----------------------------------------------------------------------
        begin_test("Test 10 - Restart after completion");
        @(negedge clk);
        start=1'b1;
        case_done=1'b1;
        @(posedge clk);
        #1;
        check_outputs(1'b1, 1'b1, 1'b0, 3'd0, expected_pattern(3'd0),
                      "restart clears all_done and ignores idle case_done");
        @(negedge clk);
        start=1'b0;
        case_done=1'b0;
        @(posedge clk);
        #1;
        check_outputs(1'b1, 1'b1, 1'b0, 3'd0, expected_pattern(3'd0),
                      "pattern 0 still valid after stale case_done");

        run_pattern_handshake(3'd0, 0, 2, 1'b0, 1'b0);
        run_pattern_handshake(3'd1, 1, 1, 1'b0, 1'b0);
        run_pattern_handshake(3'd2, 3, 3, 1'b0, 1'b0);
        run_pattern_handshake(3'd3, 2, 1, 1'b0, 1'b0);
        run_pattern_handshake(3'd4, 1, 2, 1'b0, 1'b0);
        end_test("Test 10 - Restart after completion");

        //----------------------------------------------------------------------
        // Test 7: Reset during operation (WAIT_DONE and WAIT_RELEASE) & recovery
        //----------------------------------------------------------------------
        begin_test("Test 7 - Reset during operation");
        pulse_start_and_check;
        run_pattern_handshake(3'd0, 2, 1, 1'b0, 1'b0);
        run_pattern_handshake(3'd1, 1, 2, 1'b0, 1'b0);

        // Now pattern 2 is active in ST_WAIT_DONE; wait 2 cycles then assert reset.
        for (idx=0;idx<2;idx=idx+1) begin
            @(posedge clk);
            #1;
            check_outputs(1'b1, 1'b1, 1'b0, 3'd2, expected_pattern(3'd2), "active before mid-run reset");
        end

        apply_sync_reset(2);

        @(posedge clk);
        #1;
        check_outputs(1'b0, 1'b0, 1'b0, 3'd0, {DATA_WIDTH{1'b0}}, "idle after WAIT_DONE reset");

        // Also test reset while in ST_WAIT_RELEASE (case_done held high).
        pulse_start_and_check;
        @(negedge clk);
        case_done=1'b1;
        @(posedge clk);
        #1;
        check_outputs(1'b1, 1'b0, 1'b0, 3'd0, expected_pattern(3'd0), "entered WAIT_RELEASE");
        apply_sync_reset(2);

        @(posedge clk);
        #1;
        check_outputs(1'b0, 1'b0, 1'b0, 3'd0, {DATA_WIDTH{1'b0}}, "idle after WAIT_RELEASE reset");

        // Start fresh sequence and complete all 5 patterns.
        pulse_start_and_check;
        run_pattern_handshake(3'd0, 1, 1, 1'b0, 1'b0);
        run_pattern_handshake(3'd1, 2, 2, 1'b0, 1'b0);
        run_pattern_handshake(3'd2, 4, 1, 1'b0, 1'b0);
        run_pattern_handshake(3'd3, 1, 3, 1'b0, 1'b0);
        run_pattern_handshake(3'd4, 3, 1, 1'b0, 1'b0);
        end_test("Test 7 - Reset during operation");

        //----------------------------------------------------------------------
        // Final summary
        //----------------------------------------------------------------------
        $display("====================================================================");
        if (error_count==0) begin
            $display("ALL TESTS PASSED (DATA_WIDTH=%0d, errors=%0d)", DATA_WIDTH, error_count);
        end else begin
            $display("TESTBENCH FAILED (DATA_WIDTH=%0d, errors=%0d)", DATA_WIDTH, error_count);
        end
        $display("====================================================================");
        $finish;
    end

endmodule
