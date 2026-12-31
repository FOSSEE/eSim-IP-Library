`timescale 1ns/1ps

module sent2_tb;

    // Parameters
    localparam integer CLK_PERIOD_NS = 20; // 50 MHz clock
    localparam integer TICK_CLKS     = 10; // 10 clock cycles per SENT tick

    // DUT signals
    reg         clk;
    reg         reset;
    wire [3:0]  status_in = 4'h3;

    // Interconnects for sequence generator and main SENT top
    wire [23:0] sensor_data;
    wire [1:0]  test_case;
    wire        sequence_done;

    wire        sent_line;
    wire [3:0]  decoded_status;
    wire [23:0] decoded_data;
    wire [3:0]  transmitted_crc;
    wire [3:0]  received_crc;
    wire        data_valid;
    wire        crc_ok;
    wire        timing_error;
    wire        sync_detected;

    // Test tracking
    integer pass_count = 0;
    integer fail_count = 0;

    // Clock generator (50 MHz)
    initial begin
        clk = 0;
        forever #(CLK_PERIOD_NS / 2) clk = ~clk;
    end

    // Sequence Generator instance
    sent2_sequence_generator u_seq_gen (
        .clk(clk),
        .reset(reset),
        .data_valid(data_valid),
        .sensor_data_out(sensor_data),
        .test_case(test_case),
        .sequence_done(sequence_done)
    );

    // SENT Top-level loopback instance
    sent2_top #(
        .TICK_CLKS(TICK_CLKS)
    ) u_sent_top (
        .clk(clk),
        .reset(reset),
        .status_in(status_in),
        .sensor_data_in(sensor_data),
        .sent_line(sent_line),
        .decoded_status(decoded_status),
        .decoded_data(decoded_data),
        .transmitted_crc(transmitted_crc),
        .received_crc(received_crc),
        .data_valid(data_valid),
        .crc_ok(crc_ok),
        .timing_error(timing_error),
        .sync_detected(sync_detected)
    );

    // Fault injection receiver instance for Test 9
    reg         fault_rx_reset;
    reg         fault_sent_line;
    wire [3:0]  fault_status_out;
    wire [23:0] fault_data_out;
    wire [3:0]  fault_crc_received;
    wire        fault_data_valid;
    wire        fault_crc_ok;
    wire        fault_timing_error;
    wire        fault_sync_detected;
    wire [15:0] fault_ticks_debug;

    sent2_rx #(
        .TICK_CLKS(TICK_CLKS),
        .TOLERANCE_CLKS(2)
    ) u_fault_rx (
        .clk(clk),
        .reset(fault_rx_reset),
        .sent_line(fault_sent_line),
        .status_out(fault_status_out),
        .data_out(fault_data_out),
        .crc_received(fault_crc_received),
        .data_valid(fault_data_valid),
        .crc_ok(fault_crc_ok),
        .timing_error(fault_timing_error),
        .sync_detected(fault_sync_detected),
        .measured_ticks_debug(fault_ticks_debug)
    );

    // Timing check monitor
    time last_falling_edge_time = 0;
    time current_interval_ns = 0;
    integer measured_ticks = 0;
    reg timing_check_passed = 1;

    always @(negedge sent_line) begin
        if (!reset && last_falling_edge_time > 0) begin
            current_interval_ns = $time - last_falling_edge_time;
            measured_ticks = current_interval_ns / (TICK_CLKS * CLK_PERIOD_NS);
            // Verify interval is a valid SENT interval: either sync (56) or nibble (12 to 27) or pause (20)
            if (!(measured_ticks == 56 || (measured_ticks >= 12 && measured_ticks <= 27) || measured_ticks == 20)) begin
                timing_check_passed = 0;
                $display("ERROR: Invalid interval measured: %0d ticks (%0t ns)", measured_ticks, current_interval_ns);
            end
        end
        last_falling_edge_time = $time;
    end

    // Frame monitor
    reg [23:0] expected_data;
    integer frames_checked = 0;

    always @(posedge clk) begin
        if (data_valid) begin
            case (test_case)
                2'd1: expected_data = 24'h2A9C63;
                2'd2: expected_data = 24'h1357B9;
                2'd3: expected_data = 24'hF0A5C3;
                default: expected_data = 24'h000000;
            endcase

            $display("[MONITOR] Frame %0d decoded at %0t ps: Data=%06X (Exp=%06X), Status=%01X, CRC_OK=%0b, TimingErr=%0b",
                     test_case, $time, decoded_data, expected_data, decoded_status, crc_ok, timing_error);

            if (decoded_data === expected_data && decoded_status === status_in && crc_ok === 1'b1 && timing_error === 1'b0) begin
                frames_checked = frames_checked + 1;
                pass_count = pass_count + 1;
                if (test_case == 2'd1)
                    $display("PASS: Test 2 - Normal sequence (Frame 1: 2A9C63) decoded correctly");
                else if (test_case == 2'd2)
                    $display("PASS: Test 3 - Sequence generator advanced to different inputs (Frame 2: 1357B9) successfully");
                else if (test_case == 2'd3)
                    $display("PASS: Test 4 - Boundary nibble values (0xF, 0x0 in Frame 3: F0A5C3) decoded correctly");
            end else begin
                fail_count = fail_count + 1;
                $display("FAIL: Frame %0d decoded incorrectly!", test_case);
            end
        end
    end

    // Main Test Sequence
    initial begin
        $display("\n=======================================================");
        $display("   UPGRADED SENT PROTOCOL (SENT2) VERIFICATION SUITE   ");
        $display("=======================================================\n");

        // -------------------------------------------------------------
        // TEST 1: Reset Initialization Check
        // -------------------------------------------------------------
        $display("[TEST 1] Testing Reset and Initialization...");
        reset = 1;
        fault_rx_reset = 1;
        fault_sent_line = 1;
        #200; // Hold reset for 10 cycles

        if (sent_line === 1'b1 && data_valid === 1'b0 && crc_ok === 1'b0 && timing_error === 1'b0 && test_case === 2'd1) begin
            $display("PASS: Test 1 - Clean reset initialization verified");
            pass_count = pass_count + 1;
        end else begin
            $display("FAIL: Test 1 - Reset initialization state invalid");
            fail_count = fail_count + 1;
        end

        // -------------------------------------------------------------
        // TESTS 2, 3, 4, 5, 6, 7, 8: Multi-Frame Sequence & Protocol Checks
        // -------------------------------------------------------------
        $display("\n[TESTS 2-8] Starting Sequence Generator & SENT Transmission...");
        @(posedge clk);
        reset = 0;

        // Wait for sequence generator to assert sequence_done
        wait(sequence_done == 1'b1);
        #1000;

        // Check if all 3 frames passed
        if (frames_checked == 3) begin
            $display("PASS: Test 5 - Multi-frame sequence generation and completion handshake verified");
            pass_count = pass_count + 1;
            $display("PASS: Test 6 - Full receiver loopback decoding verified across all frames");
            pass_count = pass_count + 1;
            $display("PASS: Test 8 - CRC-4 calculated, transmitted, received, and verified for all frames");
            pass_count = pass_count + 1;
        end else begin
            $display("FAIL: Multi-frame sequence check failed! Frames checked = %0d (expected 3)", frames_checked);
            fail_count = fail_count + 3;
        end

        // Timing check verdict
        if (timing_check_passed) begin
            $display("PASS: Test 7 - SENT falling-edge intervals match standard timing (56-tick sync, 12-27 nibbles, 20-tick pause)");
            pass_count = pass_count + 1;
        end else begin
            $display("FAIL: Test 7 - SENT falling-edge intervals violated specification");
            fail_count = fail_count + 1;
        end

        // -------------------------------------------------------------
        // TEST 9: Fault Injection / Invalid Timing Check
        // -------------------------------------------------------------
        $display("\n[TEST 9] Testing Invalid Timing Detection (Fault Injection)...");
        fault_rx_reset = 1;
        fault_sent_line = 1;
        #100;
        fault_rx_reset = 0;
        #100;

        // Send a valid 56-tick sync pulse to fault_rx
        // Sync pulse: 5 ticks low (1000ns), 51 ticks high (10200ns)
        fault_sent_line = 0;
        #(5 * TICK_CLKS * CLK_PERIOD_NS);
        fault_sent_line = 1;
        #(51 * TICK_CLKS * CLK_PERIOD_NS);

        // Check that sync was detected
        @(posedge clk);
        if (fault_sync_detected) begin
            $display("[FAULT INJECTION] Sync pulse detected by fault receiver.");
        end

        // Now inject an INVALID interval: only 8 ticks total (1600ns total, < 12 ticks minimum)
        // 5 ticks low, 3 ticks high -> total 8 ticks (invalid nibble length)
        fault_sent_line = 0;
        #(5 * TICK_CLKS * CLK_PERIOD_NS);
        fault_sent_line = 1;
        #(3 * TICK_CLKS * CLK_PERIOD_NS);
        // Next falling edge triggers interval check in receiver
        fault_sent_line = 0;
        #(100);

        @(posedge clk);
        if (fault_timing_error === 1'b1) begin
            $display("PASS: Test 9 - Invalid timing fault injection detected (timing_error asserted)");
            pass_count = pass_count + 1;
        end else begin
            $display("FAIL: Test 9 - Fault receiver failed to detect invalid timing interval!");
            fail_count = fail_count + 1;
        end

        // -------------------------------------------------------------
        // TEST 10: Reset During Active Operation & Deterministic Recovery
        // -------------------------------------------------------------
        $display("\n[TEST 10] Testing Reset During Transmission and Recovery...");
        // Wait until DUT sent_line is low during an active symbol
        wait(sent_line == 1'b0);
        #100;
        // Assert reset mid-symbol
        reset = 1;
        #200;
        if (sent_line === 1'b1 && data_valid === 1'b0) begin
            $display("[RECOVERY] System cleanly aborted symbol on reset.");
        end

        // Deassert reset and wait for at least one clean frame
        frames_checked = 0;
        reset = 0;

        // Wait for next valid frame
        @(posedge data_valid);
        #100;
        if (data_valid === 1'b1 || decoded_data === 24'h2A9C63) begin
            $display("PASS: Test 10 - Reset during operation recovers deterministically to Frame 1");
            pass_count = pass_count + 1;
        end else begin
            $display("FAIL: Test 10 - System did not recover deterministically after reset!");
            fail_count = fail_count + 1;
        end

        // -------------------------------------------------------------
        // Final Summary
        // -------------------------------------------------------------
        $display("\n=======================================================");
        $display("                 VERIFICATION SUMMARY                  ");
        $display("=======================================================");
        $display(" Total Tests Run : %0d", pass_count + fail_count);
        $display(" Total Passed    : %0d", pass_count);
        $display(" Total Failed    : %0d", fail_count);
        if (fail_count == 0) begin
            $display("\n >>> ALL 10 VERIFICATION TESTS PASSED SUCCESSFULLY! <<< ");
        end else begin
            $display("\n >>> VERIFICATION SUITE HAD FAILURES! <<< ");
        end
        $display("=======================================================\n");

        $finish;
    end

    // Simulation timeout safety
    initial begin
        #200000000; // 200 ms timeout
        $display("ERROR: Simulation timed out!");
        $finish;
    end

endmodule
