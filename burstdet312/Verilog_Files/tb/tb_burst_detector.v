`timescale 1ns/1ps

module tb_burst_detector;

    localparam CLK_PERIOD=10;
    localparam MIN_PULSES=4;
    localparam MAX_GAP_CYCLES=8;
    localparam COUNTER_WIDTH=8;
    localparam GAP_COUNTER_WIDTH=16;
    localparam OVF_COUNTER_WIDTH=3; // Max count = 7 for easy overflow testing
    localparam PULSE_HIGH_CYCLES=1;
    localparam IDLE_WAIT_CYCLES=MAX_GAP_CYCLES+6;

    reg clk;
    reg reset_n;
    reg pulse_in;
    reg pulse_in_ovf;

    // Outputs from default-parameter DUT (TC1 - TC9)
    wire busy;
    wire burst_done;
    wire burst_detected;
    wire [COUNTER_WIDTH-1:0] burst_pulse_count;
    wire burst_overflow;

    // Outputs from small-COUNTER_WIDTH DUT (TC10)
    wire ovf_busy;
    wire ovf_burst_done;
    wire ovf_burst_detected;
    wire [7:0] ovf_burst_pulse_count;
    wire ovf_burst_overflow;

    // Test accounting
    integer pass_count;
    integer fail_count;
    integer error_count;

    // Cycle-accurate monitor state
    reg monitor_en;
    reg monitor_ovf;
    reg prev_mon_done;
    reg prev_mon_det;
    reg [COUNTER_WIDTH-1:0] prev_mon_cnt;
    reg prev_mon_ovf;
    reg prev_mon_busy;

    integer cap_idx;
    integer cap_count [0:15];
    reg cap_det [0:15];
    reg cap_ovf [0:15];
    reg cap_busy_at_done [0:15];
    integer busy_high_cycles;
    integer busy_fall_edges;
    reg mon_err_pulse_width;
    reg mon_err_det_no_done;
    reg mon_err_retention;

    // Default DUT instance (MIN_PULSES=4, MAX_GAP_CYCLES=8, COUNTER_WIDTH=8)
    burst_detector #(
        .MIN_PULSES(MIN_PULSES),
        .MAX_GAP_CYCLES(MAX_GAP_CYCLES),
        .COUNTER_WIDTH(COUNTER_WIDTH),
        .GAP_COUNTER_WIDTH(GAP_COUNTER_WIDTH)
    ) u_dut (
        .clk(clk),
        .reset_n(reset_n),
        .pulse_in(pulse_in),
        .busy(busy),
        .burst_done(burst_done),
        .burst_detected(burst_detected),
        .burst_pulse_count(burst_pulse_count),
        .burst_overflow(burst_overflow)
    );

    // Small COUNTER_WIDTH DUT instance for TC10 overflow testing (max count = 7)
    burst_detector #(
        .MIN_PULSES(MIN_PULSES),
        .MAX_GAP_CYCLES(MAX_GAP_CYCLES),
        .COUNTER_WIDTH(OVF_COUNTER_WIDTH),
        .GAP_COUNTER_WIDTH(GAP_COUNTER_WIDTH)
    ) u_dut_ovf (
        .clk(clk),
        .reset_n(reset_n),
        .pulse_in(pulse_in_ovf),
        .busy(ovf_busy),
        .burst_done(ovf_burst_done),
        .burst_detected(ovf_burst_detected),
        .burst_pulse_count(ovf_burst_pulse_count),
        .burst_overflow(ovf_burst_overflow)
    );

    // Clock generation
    initial begin
        clk=1'b0;
        forever #(CLK_PERIOD/2) clk=~clk;
    end

    // Selected monitor signals
    wire mon_busy=monitor_ovf?ovf_busy:busy;
    wire mon_done=monitor_ovf?ovf_burst_done:burst_done;
    wire mon_det=monitor_ovf?ovf_burst_detected:burst_detected;
    wire [COUNTER_WIDTH-1:0] mon_cnt=monitor_ovf?ovf_burst_pulse_count:burst_pulse_count;
    wire mon_ovf=monitor_ovf?ovf_burst_overflow:burst_overflow;

    // Background cycle-by-cycle output checker (samples 1ns after posedge clk)
    always @(posedge clk) begin
        if (monitor_en&&reset_n) begin
            #1;
            if (prev_mon_done&&mon_done) begin
                mon_err_pulse_width=1'b1;
                $display("  [ERROR] %0t ns: burst_done remained HIGH for >1 cycle.", $time);
            end
            if (prev_mon_det&&mon_det) begin
                mon_err_pulse_width=1'b1;
                $display("  [ERROR] %0t ns: burst_detected remained HIGH for >1 cycle.", $time);
            end
            if (mon_det&&!mon_done) begin
                mon_err_det_no_done=1'b1;
                $display("  [ERROR] %0t ns: burst_detected asserted without burst_done.", $time);
            end
            if (!mon_done&&(cap_idx>0)) begin
                if ((mon_cnt!==prev_mon_cnt)||(mon_ovf!==prev_mon_ovf)) begin
                    mon_err_retention=1'b1;
                    $display("  [ERROR] %0t ns: latched count/overflow changed before next burst_done.", $time);
                end
            end

            if (mon_busy) begin
                busy_high_cycles=busy_high_cycles+1;
            end
            if (prev_mon_busy&&!mon_busy) begin
                busy_fall_edges=busy_fall_edges+1;
            end

            if (mon_done) begin
                if (cap_idx<16) begin
                    cap_count[cap_idx]=mon_cnt;
                    cap_det[cap_idx]=mon_det;
                    cap_ovf[cap_idx]=mon_ovf;
                    cap_busy_at_done[cap_idx]=mon_busy;
                end
                cap_idx=cap_idx+1;
            end

            prev_mon_done=mon_done;
            prev_mon_det=mon_det;
            prev_mon_cnt=mon_cnt;
            prev_mon_ovf=mon_ovf;
            prev_mon_busy=mon_busy;
        end
    end

    // Reset monitor capture state before starting a test case
    task clear_monitor;
        input use_ovf;
        integer idx;
        begin
            monitor_en=1'b0;
            monitor_ovf=use_ovf;
            cap_idx=0;
            busy_high_cycles=0;
            busy_fall_edges=0;
            mon_err_pulse_width=1'b0;
            mon_err_det_no_done=1'b0;
            mon_err_retention=1'b0;
            prev_mon_done=1'b0;
            prev_mon_det=1'b0;
            prev_mon_busy=1'b0;
            prev_mon_cnt={COUNTER_WIDTH{1'b0}};
            prev_mon_ovf=1'b0;
            for (idx=0; idx<16; idx=idx+1) begin
                cap_count[idx]=0;
                cap_det[idx]=1'b0;
                cap_ovf[idx]=1'b0;
                cap_busy_at_done[idx]=1'b0;
            end
        end
    endtask

    // Apply active-low reset and verify all outputs clear cleanly
    task apply_reset;
        begin
            monitor_en=1'b0;
            @(negedge clk);
            reset_n=1'b0;
            pulse_in=1'b0;
            pulse_in_ovf=1'b0;
            repeat (4) @(posedge clk);
            #1;
            if (busy!==1'b0||burst_done!==1'b0||burst_detected!==1'b0||
                burst_pulse_count!=={COUNTER_WIDTH{1'b0}}||burst_overflow!==1'b0||
                ovf_busy!==1'b0||ovf_burst_done!==1'b0||ovf_burst_detected!==1'b0||
                ovf_burst_pulse_count!==8'd0||ovf_burst_overflow!==1'b0) begin
                $display("  [ERROR] %0t ns: outputs not cleared during reset.", $time);
                error_count=error_count+1;
            end
            @(negedge clk);
            reset_n=1'b1;
            @(posedge clk);
        end
    endtask

    // Generate a single synchronous pulse aligned to negedge clk
    task send_pulse;
        input use_ovf;
        input integer high_cycles;
        begin
            @(negedge clk);
            if (use_ovf)
                pulse_in_ovf=1'b1;
            else
                pulse_in=1'b1;
            repeat (high_cycles) @(negedge clk);
            if (use_ovf)
                pulse_in_ovf=1'b0;
            else
                pulse_in=1'b0;
        end
    endtask

    // Wait remaining low cycles so consecutive rising edges are gap_cycles apart.
    // Note: send_pulse advances 1 negedge before driving pulse_in=1, so subtract 1.
    task wait_gap_after_pulse;
        input integer gap_cycles;
        input integer high_cycles;
        integer low_cycles;
        begin
            low_cycles=gap_cycles-high_cycles-1;
            if (low_cycles>0) begin
                repeat (low_cycles) @(negedge clk);
            end
        end
    endtask

    // Generate N pulses with fixed rising-edge-to-rising-edge spacing
    task send_burst_pulses;
        input use_ovf;
        input integer num_pulses;
        input integer gap_cycles;
        input integer high_cycles;
        integer p;
        begin
            for (p=0; p<num_pulses; p=p+1) begin
                send_pulse(use_ovf, high_cycles);
                if (p<(num_pulses-1)) begin
                    wait_gap_after_pulse(gap_cycles, high_cycles);
                end
            end
        end
    endtask

    // Wait specified clock cycles
    task wait_cycles;
        input integer n_cycles;
        begin
            repeat (n_cycles) @(posedge clk);
        end
    endtask

    // Verify a single captured burst entry
    task check_burst_entry;
        input integer entry_idx;
        input integer exp_count;
        input exp_det;
        input exp_ovf;
        inout integer tc_errors;
        begin
            if (entry_idx>=cap_idx) begin
                $display("  [ERROR] Expected burst entry %0d, but only %0d burst(s) completed.", entry_idx, cap_idx);
                tc_errors=tc_errors+1;
            end else begin
                if (cap_count[entry_idx]!==exp_count) begin
                    $display("  [ERROR] Burst[%0d] burst_pulse_count = %0d, expected %0d.", entry_idx, cap_count[entry_idx], exp_count);
                    tc_errors=tc_errors+1;
                end
                if (cap_det[entry_idx]!==exp_det) begin
                    $display("  [ERROR] Burst[%0d] burst_detected = %b, expected %b.", entry_idx, cap_det[entry_idx], exp_det);
                    tc_errors=tc_errors+1;
                end
                if (cap_ovf[entry_idx]!==exp_ovf) begin
                    $display("  [ERROR] Burst[%0d] burst_overflow = %b, expected %b.", entry_idx, cap_ovf[entry_idx], exp_ovf);
                    tc_errors=tc_errors+1;
                end
                if (cap_busy_at_done[entry_idx]!==1'b0) begin
                    $display("  [ERROR] Burst[%0d] busy was HIGH (%b) on burst_done.", entry_idx, cap_busy_at_done[entry_idx]);
                    tc_errors=tc_errors+1;
                end
            end
        end
    endtask

    // Verify monitor health and record PASS/FAIL for a test case
    task report_tc_result;
        input [8*80-1:0] tc_name;
        input integer tc_errors;
        integer total_tc_err;
        begin
            total_tc_err=tc_errors;
            if (mon_err_pulse_width) total_tc_err=total_tc_err+1;
            if (mon_err_det_no_done) total_tc_err=total_tc_err+1;
            if (mon_err_retention) total_tc_err=total_tc_err+1;

            if (total_tc_err==0) begin
                pass_count=pass_count+1;
                $display("[PASS] %0s", tc_name);
            end else begin
                fail_count=fail_count+1;
                error_count=error_count+total_tc_err;
                $display("[FAIL] %0s (%0d error(s))", tc_name, total_tc_err);
            end
        end
    endtask

    // Individual test cases
    integer tc_err;

    initial begin
        $dumpfile("waveforms/burst_detector.vcd");
        $dumpvars(0, tb_burst_detector);

        pass_count=0;
        fail_count=0;
        error_count=0;
        reset_n=1'b0;
        pulse_in=1'b0;
        pulse_in_ovf=1'b0;
        clear_monitor(1'b0);

        $display("============================================================");
        $display("  Burst Detector IP Self-Checking Testbench");
        $display("============================================================");

        // ------------------------------------------------------------
        // TC1: No input pulses -> No burst detection
        // ------------------------------------------------------------
        apply_reset();
        tc_err=0;
        clear_monitor(1'b0);
        monitor_en=1'b1;
        wait_cycles(25);
        monitor_en=1'b0;
        if (cap_idx!==0) begin
            $display("  [ERROR] TC1 expected 0 burst_done events, got %0d.", cap_idx);
            tc_err=tc_err+1;
        end
        if (busy_high_cycles!==0) begin
            $display("  [ERROR] TC1 expected busy=0 throughout, got %0d HIGH cycles.", busy_high_cycles);
            tc_err=tc_err+1;
        end
        if (burst_pulse_count!==0||burst_overflow!==1'b0) begin
            $display("  [ERROR] TC1 expected count=0, overflow=0.");
            tc_err=tc_err+1;
        end
        report_tc_result("TC1: No input pulses", tc_err);

        // ------------------------------------------------------------
        // TC2: One pulse -> Invalid burst
        // ------------------------------------------------------------
        apply_reset();
        tc_err=0;
        clear_monitor(1'b0);
        monitor_en=1'b1;
        send_burst_pulses(1'b0, 1, 3, PULSE_HIGH_CYCLES);
        wait_cycles(IDLE_WAIT_CYCLES);
        monitor_en=1'b0;
        if (cap_idx!==1) begin
            $display("  [ERROR] TC2 expected 1 burst_done event, got %0d.", cap_idx);
            tc_err=tc_err+1;
        end
        if (busy_high_cycles==0||busy_fall_edges!==1) begin
            $display("  [ERROR] TC2 expected 1 continuous busy window.");
            tc_err=tc_err+1;
        end
        check_burst_entry(0, 1, 1'b0, 1'b0, tc_err);
        if (burst_pulse_count!==1||burst_overflow!==1'b0||busy!==1'b0) tc_err=tc_err+1;
        report_tc_result("TC2: One pulse (invalid burst)", tc_err);

        // ------------------------------------------------------------
        // TC3: Two pulses -> Invalid burst
        // ------------------------------------------------------------
        apply_reset();
        tc_err=0;
        clear_monitor(1'b0);
        monitor_en=1'b1;
        send_burst_pulses(1'b0, 2, 4, PULSE_HIGH_CYCLES);
        wait_cycles(IDLE_WAIT_CYCLES);
        monitor_en=1'b0;
        if (cap_idx!==1) tc_err=tc_err+1;
        if (busy_fall_edges!==1) tc_err=tc_err+1;
        check_burst_entry(0, 2, 1'b0, 1'b0, tc_err);
        if (burst_pulse_count!==2||burst_overflow!==1'b0||busy!==1'b0) tc_err=tc_err+1;
        report_tc_result("TC3: Two pulses (invalid burst)", tc_err);

        // ------------------------------------------------------------
        // TC4: Exactly four pulses -> Valid burst
        // ------------------------------------------------------------
        apply_reset();
        tc_err=0;
        clear_monitor(1'b0);
        monitor_en=1'b1;
        send_burst_pulses(1'b0, 4, 3, PULSE_HIGH_CYCLES);
        wait_cycles(IDLE_WAIT_CYCLES);
        monitor_en=1'b0;
        if (cap_idx!==1) tc_err=tc_err+1;
        if (busy_fall_edges!==1) tc_err=tc_err+1;
        check_burst_entry(0, 4, 1'b1, 1'b0, tc_err);
        if (burst_pulse_count!==4||burst_overflow!==1'b0||busy!==1'b0) tc_err=tc_err+1;
        report_tc_result("TC4: Exactly four pulses (valid burst)", tc_err);

        // ------------------------------------------------------------
        // TC5: Six pulses (2-cycle wide pulses) -> Valid burst
        // ------------------------------------------------------------
        apply_reset();
        tc_err=0;
        clear_monitor(1'b0);
        monitor_en=1'b1;
        send_burst_pulses(1'b0, 6, 4, 2);
        wait_cycles(IDLE_WAIT_CYCLES);
        monitor_en=1'b0;
        if (cap_idx!==1) tc_err=tc_err+1;
        if (busy_fall_edges!==1) tc_err=tc_err+1;
        check_burst_entry(0, 6, 1'b1, 1'b0, tc_err);
        if (burst_pulse_count!==6||burst_overflow!==1'b0||busy!==1'b0) tc_err=tc_err+1;
        report_tc_result("TC5: Six pulses (valid burst)", tc_err);

        // ------------------------------------------------------------
        // TC6: Multiple pulses with varying gaps < timeout -> 1 burst
        // ------------------------------------------------------------
        apply_reset();
        tc_err=0;
        clear_monitor(1'b0);
        monitor_en=1'b1;
        send_pulse(1'b0, PULSE_HIGH_CYCLES);
        wait_gap_after_pulse(2, PULSE_HIGH_CYCLES);
        send_pulse(1'b0, PULSE_HIGH_CYCLES);
        wait_gap_after_pulse(5, PULSE_HIGH_CYCLES);
        send_pulse(1'b0, PULSE_HIGH_CYCLES);
        wait_gap_after_pulse(7, PULSE_HIGH_CYCLES);
        send_pulse(1'b0, PULSE_HIGH_CYCLES);
        wait_gap_after_pulse(3, PULSE_HIGH_CYCLES);
        send_pulse(1'b0, PULSE_HIGH_CYCLES);
        wait_cycles(IDLE_WAIT_CYCLES);
        monitor_en=1'b0;
        if (cap_idx!==1) tc_err=tc_err+1;
        if (busy_fall_edges!==1) tc_err=tc_err+1;
        check_burst_entry(0, 5, 1'b1, 1'b0, tc_err);
        report_tc_result("TC6: Variable sub-timeout gaps (one continuous burst)", tc_err);

        // ------------------------------------------------------------
        // TC7: Pulses separated by gap > timeout -> Separate bursts
        // ------------------------------------------------------------
        apply_reset();
        tc_err=0;
        clear_monitor(1'b0);
        monitor_en=1'b1;
        send_burst_pulses(1'b0, 4, 3, PULSE_HIGH_CYCLES);
        wait_gap_after_pulse(12, PULSE_HIGH_CYCLES);
        send_burst_pulses(1'b0, 5, 3, PULSE_HIGH_CYCLES);
        wait_cycles(IDLE_WAIT_CYCLES);
        monitor_en=1'b0;
        if (cap_idx!==2) begin
            $display("  [ERROR] TC7 expected 2 separate bursts, got %0d.", cap_idx);
            tc_err=tc_err+1;
        end
        if (busy_fall_edges!==2) tc_err=tc_err+1;
        check_burst_entry(0, 4, 1'b1, 1'b0, tc_err);
        check_burst_entry(1, 5, 1'b1, 1'b0, tc_err);
        if (burst_pulse_count!==5||burst_overflow!==1'b0) tc_err=tc_err+1;
        report_tc_result("TC7: Gap > timeout separates burst groups", tc_err);

        // ------------------------------------------------------------
        // TC8: Pulses arriving on & just past timeout boundary (8 vs 9)
        // ------------------------------------------------------------
        apply_reset();
        tc_err=0;
        clear_monitor(1'b0);
        monitor_en=1'b1;
        // Part A: 4 pulses spaced by exact MAX_GAP_CYCLES (8) -> 1 burst
        send_burst_pulses(1'b0, 4, MAX_GAP_CYCLES, PULSE_HIGH_CYCLES);
        // Part B: gap = MAX_GAP_CYCLES + 1 (9) splits into 2nd burst of 2 pulses
        wait_gap_after_pulse(MAX_GAP_CYCLES+1, PULSE_HIGH_CYCLES);
        send_burst_pulses(1'b0, 2, 3, PULSE_HIGH_CYCLES);
        wait_cycles(IDLE_WAIT_CYCLES);
        monitor_en=1'b0;
        if (cap_idx!==2) begin
            $display("  [ERROR] TC8 expected 2 bursts (8-cycle merged, 9-cycle split), got %0d.", cap_idx);
            tc_err=tc_err+1;
        end
        if (busy_fall_edges!==2) tc_err=tc_err+1;
        check_burst_entry(0, 4, 1'b1, 1'b0, tc_err);
        check_burst_entry(1, 2, 1'b0, 1'b0, tc_err);
        report_tc_result("TC8: Exact timeout boundary priority (gap=8 extends, gap=9 splits)", tc_err);

        // ------------------------------------------------------------
        // TC9: Reset while a burst is active -> All state cleared
        // ------------------------------------------------------------
        apply_reset();
        tc_err=0;
        clear_monitor(1'b0);
        // First finish a valid burst so burst_pulse_count = 4 is latched
        send_burst_pulses(1'b0, 4, 3, PULSE_HIGH_CYCLES);
        wait_cycles(IDLE_WAIT_CYCLES);
        if (burst_pulse_count!==4) begin
            $display("  [ERROR] TC9 setup failed to latch count=4.");
            tc_err=tc_err+1;
        end
        // Start an active burst of 2 pulses and confirm busy == 1
        send_burst_pulses(1'b0, 2, 3, PULSE_HIGH_CYCLES);
        wait_cycles(2);
        #1;
        if (busy!==1'b1) begin
            $display("  [ERROR] TC9 expected busy=1 during active burst before reset.");
            tc_err=tc_err+1;
        end
        // Assert active-low reset while active
        @(negedge clk);
        reset_n=1'b0;
        #1;
        if (busy!==1'b0||burst_done!==1'b0||burst_detected!==1'b0||
            burst_pulse_count!==0||burst_overflow!==1'b0) begin
            $display("  [ERROR] TC9 reset did not clear busy/done/detected/count/overflow.");
            tc_err=tc_err+1;
        end
        repeat (2) @(posedge clk);
        @(negedge clk);
        reset_n=1'b1;
        // Verify no residual burst completes after reset release
        clear_monitor(1'b0);
        monitor_en=1'b1;
        wait_cycles(IDLE_WAIT_CYCLES);
        if (cap_idx!==0||busy_high_cycles!==0) begin
            $display("  [ERROR] TC9 residual activity observed after reset release.");
            tc_err=tc_err+1;
        end
        // Verify normal recovery with a fresh 4-pulse burst
        send_burst_pulses(1'b0, 4, 3, PULSE_HIGH_CYCLES);
        wait_cycles(IDLE_WAIT_CYCLES);
        monitor_en=1'b0;
        if (cap_idx!==1) tc_err=tc_err+1;
        check_burst_entry(0, 4, 1'b1, 1'b0, tc_err);
        report_tc_result("TC9: Reset while burst is active", tc_err);

        // ------------------------------------------------------------
        // TC10: Pulse counter overflow (COUNTER_WIDTH = 3 -> max = 7)
        // ------------------------------------------------------------
        apply_reset();
        tc_err=0;
        clear_monitor(1'b1);
        monitor_en=1'b1;
        // Send 10 pulses (exceeds 7) -> saturates at 7 and sets burst_overflow=1
        send_burst_pulses(1'b1, 10, 3, PULSE_HIGH_CYCLES);
        wait_cycles(IDLE_WAIT_CYCLES);
        // Send non-overflowing burst of 4 pulses -> burst_overflow clears to 0
        send_burst_pulses(1'b1, 4, 3, PULSE_HIGH_CYCLES);
        wait_cycles(IDLE_WAIT_CYCLES);
        monitor_en=1'b0;
        if (cap_idx!==2) begin
            $display("  [ERROR] TC10 expected 2 bursts on overflow DUT, got %0d.", cap_idx);
            tc_err=tc_err+1;
        end
        check_burst_entry(0, 7, 1'b1, 1'b1, tc_err);
        check_burst_entry(1, 4, 1'b1, 1'b0, tc_err);
        if (ovf_burst_pulse_count!==4||ovf_burst_overflow!==1'b0) tc_err=tc_err+1;
        report_tc_result("TC10: Pulse counter saturation & overflow flag", tc_err);

        // ------------------------------------------------------------
        // Final Summary
        // ------------------------------------------------------------
        $display("============================================================");
        $display("  Simulation Summary: %0d PASSED, %0d FAILED (%0d total errors)",
                 pass_count, fail_count, error_count);
        $display("============================================================");

        if (fail_count!=0||error_count!=0) begin
            $fatal(1);
        end
        $finish;
    end

endmodule
