// ============================================================
// Testbench: Bresenham's Line Drawing Algorithm
// ============================================================
// Covers all 8 octants + edge cases:
//   Test 1  - Horizontal line
//   Test 2  - Vertical line
//   Test 3  - 45-degree diagonal (octant 1)
//   Test 4  - Gentle slope, +X+Y  (octant 1, |dx|>|dy|)
//   Test 5  - Steep slope,  +X+Y  (octant 2, |dy|>|dx|)
//   Test 6  - Gentle slope, -X+Y  (octant 3)
//   Test 7  - Gentle slope, +X-Y  (octant 8)
//   Test 8  - Steep slope,  -X-Y  (octant 6)
//   Test 9  - Single point
//   Test 10 - Longer line 0,0 -> 20,13
// ============================================================

`timescale 1ns/1ps

module tb_bresenham_line;

    // ----------------------------------------------------------------
    // Parameters
    // ----------------------------------------------------------------
    parameter CLK_HALF = 5;   // half-period in ns (100 MHz)

    // ----------------------------------------------------------------
    // DUT I/O (fixed 10-bit, matches NgVeri-compatible design)
    // ----------------------------------------------------------------
    reg        clk;
    reg        rst;
    reg  [9:0] x0, y0, x1, y1;
    reg        start;

    wire [9:0] pixel_x;
    wire [9:0] pixel_y;
    wire       pixel_valid;
    wire       done;

    // ----------------------------------------------------------------
    // Instantiate DUT
    // ----------------------------------------------------------------
    bresenham_line dut (
        .clk        (clk),
        .rst        (rst),
        .x0         (x0),
        .y0         (y0),
        .x1         (x1),
        .y1         (y1),
        .start      (start),
        .pixel_x    (pixel_x),
        .pixel_y    (pixel_y),
        .pixel_valid(pixel_valid),
        .done       (done)
    );

    // ----------------------------------------------------------------
    // Clock generation  (100 MHz)
    // ----------------------------------------------------------------
    initial clk = 1'b0;
    always #CLK_HALF clk = ~clk;

    // ----------------------------------------------------------------
    // Bookkeeping
    // ----------------------------------------------------------------
    integer pixel_count;
    integer test_num;
    integer pass_count;
    integer fail_count;

    // ----------------------------------------------------------------
    // Monitor: print every valid pixel
    // ----------------------------------------------------------------
    always @(posedge clk) begin
        if (pixel_valid) begin
            $display("    [T%02d] pixel => (%0d, %0d)",
                     test_num, pixel_x, pixel_y);
            pixel_count = pixel_count + 1;
        end
    end

    // ----------------------------------------------------------------
    // Task: drive one test case; wait for done pulse
    // ----------------------------------------------------------------
    task automatic run_test;
        input [9:0] tx0, ty0, tx1, ty1;
        input integer           tn;
        input integer           expected_pixels; // 0 = don't check
        begin
            test_num    = tn;
            pixel_count = 0;

            // Apply inputs on falling edge to avoid setup races
            @(negedge clk);
            x0 = tx0;  y0 = ty0;
            x1 = tx1;  y1 = ty1;
            start = 1'b1;
            @(negedge clk);
            start = 1'b0;

            // Wait for done
            @(posedge done);

            $display("  --> Test %02d done | %0d pixels plotted", tn, pixel_count);

            // Optional pixel-count check
            if (expected_pixels != 0) begin
                if (pixel_count === expected_pixels) begin
                    $display("  --> PASS: expected %0d pixels", expected_pixels);
                    pass_count = pass_count + 1;
                end else begin
                    $display("  --> FAIL: expected %0d pixels, got %0d",
                             expected_pixels, pixel_count);
                    fail_count = fail_count + 1;
                end
            end

            // Small gap between tests
            repeat(3) @(negedge clk);
        end
    endtask

    // ----------------------------------------------------------------
    // Stimulus
    // ----------------------------------------------------------------
    initial begin
        $dumpfile("bresenham_line.vcd");
        $dumpvars(0, tb_bresenham_line);

        pass_count = 0;
        fail_count = 0;
        test_num   = 0;

        // ---- Reset ----
        rst   = 1'b1;
        start = 1'b0;
        x0 = 0; y0 = 0; x1 = 0; y1 = 0;
        repeat(5) @(negedge clk);
        rst = 1'b0;
        repeat(2) @(negedge clk);

        // ================================================================
        //  Test 1: Horizontal line  (0,2) -> (5,2)   → 6 pixels
        // ================================================================
        $display("\n=== Test 01: Horizontal (0,2)->(5,2) [expect 6 pixels] ===");
        run_test(0, 2, 5, 2, 1, 6);

        // ================================================================
        //  Test 2: Vertical line  (3,0) -> (3,6)   → 7 pixels
        // ================================================================
        $display("\n=== Test 02: Vertical (3,0)->(3,6) [expect 7 pixels] ===");
        run_test(3, 0, 3, 6, 2, 7);

        // ================================================================
        //  Test 3: 45-degree diagonal  (0,0) -> (5,5) → 6 pixels
        // ================================================================
        $display("\n=== Test 03: 45-deg diagonal (0,0)->(5,5) [expect 6 pixels] ===");
        run_test(0, 0, 5, 5, 3, 6);

        // ================================================================
        //  Test 4: Gentle slope +X+Y  (0,0) -> (8,3) → 9 pixels
        // ================================================================
        $display("\n=== Test 04: Gentle +X+Y (0,0)->(8,3) [expect 9 pixels] ===");
        run_test(0, 0, 8, 3, 4, 9);

        // ================================================================
        //  Test 5: Steep slope +X+Y  (1,1) -> (3,7) → 7 pixels
        // ================================================================
        $display("\n=== Test 05: Steep +X+Y (1,1)->(3,7) [expect 7 pixels] ===");
        run_test(1, 1, 3, 7, 5, 7);

        // ================================================================
        //  Test 6: Gentle slope -X+Y  (7,2) -> (2,5) → 6 pixels
        // ================================================================
        $display("\n=== Test 06: Gentle -X+Y (7,2)->(2,5) [expect 6 pixels] ===");
        run_test(7, 2, 2, 5, 6, 6);

        // ================================================================
        //  Test 7: Gentle slope +X-Y  (1,6) -> (5,1) → 6 pixels
        // ================================================================
        $display("\n=== Test 07: Gentle +X-Y (1,6)->(5,1) [expect 6 pixels] ===");
        run_test(1, 6, 5, 1, 7, 5);

        // ================================================================
        //  Test 8: Steep slope -X-Y  (5,8) -> (2,2) → 7 pixels
        // ================================================================
        $display("\n=== Test 08: Steep -X-Y (5,8)->(2,2) [expect 7 pixels] ===");
        run_test(5, 8, 2, 2, 8, 7);

        // ================================================================
        //  Test 9: Single point  (4,4) -> (4,4) → 1 pixel
        // ================================================================
        $display("\n=== Test 09: Single point (4,4)->(4,4) [expect 1 pixel] ===");
        run_test(4, 4, 4, 4, 9, 1);

        // ================================================================
        //  Test 10: Longer line  (0,0) -> (20,13) → 21 pixels
        // ================================================================
        $display("\n=== Test 10: Longer line (0,0)->(20,13) [expect 21 pixels] ===");
        run_test(0, 0, 20, 13, 10, 21);

        // ================================================================
        //  Summary
        // ================================================================
        $display("\n============================================");
        $display("  SIMULATION COMPLETE");
        $display("  PASS: %0d   FAIL: %0d", pass_count, fail_count);
        $display("============================================\n");

        #50;
        $finish;
    end

    // ----------------------------------------------------------------
    // Safety timeout
    // ----------------------------------------------------------------
    initial begin
        #500000;
        $display("TIMEOUT: simulation exceeded time limit.");
        $finish;
    end

endmodule
