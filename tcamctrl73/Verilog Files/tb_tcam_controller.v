// =============================================================================
// Testbench: Ternary Content Addressable Memory (TCAM) Controller
// eSim / NgVeri Compatible Version
// =============================================================================
// Fixed for eSim NgVeri:
//   - No parameter arithmetic in wire/reg widths (all literal numbers)
//   - No parameterised DUT instantiation
//   - No for-loop in initial block for writes (each write is explicit)
//   - Task port widths use literal numbers only
//
// Tests:
//   1. Reset — all entries invalid, any search must miss
//   2. Exact-match writes and lookups
//   3. Ternary (don't-care) mask lookup
//   4. Priority resolution — two entries match; lowest index wins
//   5. Miss — no entry matches the search key
//   6. Overwrite an existing entry
//   7. All-don't-care wildcard entry
//   8. Multiple entries, specific key searches
// =============================================================================

`timescale 1ns / 1ps

module tb_tcam_controller;

    // =========================================================================
    // Signal declarations (literal widths — no parameter arithmetic)
    // =========================================================================
    reg        Clk;
    reg        Rst_n;
    reg        WrEn;
    reg  [3:0] WrAddr;
    reg  [7:0] WrData;
    reg  [7:0] WrMask;
    reg  [7:0] SearchKey;

    wire        Hit;
    wire [3:0]  HitAddr;
    wire [15:0] HitVec;

    // =========================================================================
    // DUT instantiation (no parameter override — DUT is hardcoded)
    // =========================================================================
    tcam_controller DUT (
        .Clk      (Clk),
        .Rst_n    (Rst_n),
        .WrEn     (WrEn),
        .WrAddr   (WrAddr),
        .WrData   (WrData),
        .WrMask   (WrMask),
        .SearchKey(SearchKey),
        .Hit      (Hit),
        .HitAddr  (HitAddr),
        .HitVec   (HitVec)
    );

    // =========================================================================
    // Clock generation  (10 ns period = 100 MHz)
    // =========================================================================
    initial Clk = 1'b0;
    always #5 Clk = ~Clk;

    // =========================================================================
    // Helper tasks (all widths are literals)
    // =========================================================================

    task tcam_write;
        input [3:0] addr;
        input [7:0] data;
        input [7:0] mask;
        begin
            @(negedge Clk);
            WrEn   = 1'b1;
            WrAddr = addr;
            WrData = data;
            WrMask = mask;
            @(posedge Clk); #1;
            WrEn = 1'b0;
        end
    endtask

    task tcam_search;
        input [7:0] key;
        begin
            @(negedge Clk);
            WrEn      = 1'b0;
            SearchKey = key;
            @(posedge Clk); #1;
            @(posedge Clk); #1;
        end
    endtask

    task show_result;
        input [7:0] key;
        begin
            $display("  Key=0x%02h | Hit=%b  HitAddr=%0d  HitVec=%016b",
                     key, Hit, HitAddr, HitVec);
        end
    endtask

    task check_result;
        input        exp_hit;
        input [3:0]  exp_addr;
        input [7:0]  key;
        input [7:0]  test_id;
        begin
            if (Hit !== exp_hit || (exp_hit && HitAddr !== exp_addr))
                $display("  [FAIL] T%0d Key=0x%02h Exp:Hit=%b Addr=%0d Got:Hit=%b Addr=%0d",
                         test_id, key, exp_hit, exp_addr, Hit, HitAddr);
            else
                $display("  [PASS] T%0d Key=0x%02h", test_id, key);
        end
    endtask

    // =========================================================================
    // Test sequence
    // =========================================================================
    initial begin
        $dumpfile("tcam_controller_waves.vcd");
        $dumpvars(0, tb_tcam_controller);

        // Initialise
        Rst_n     = 1'b0;
        WrEn      = 1'b0;
        WrAddr    = 4'h0;
        WrData    = 8'h00;
        WrMask    = 8'h00;
        SearchKey = 8'h00;

        // -----------------------------------------------------------------
        // TEST 1: Reset — all entries invalid
        // -----------------------------------------------------------------
        $display("\n=== TEST 1: Reset Behaviour ===");
        repeat(3) @(posedge Clk);
        Rst_n = 1'b1;
        @(posedge Clk); #1;

        tcam_search(8'hAB);
        show_result(8'hAB);
        check_result(1'b0, 4'h0, 8'hAB, 8'd1);

        // -----------------------------------------------------------------
        // TEST 2: Exact-match write and lookup
        //   Entry 0 : 0xA5, mask 0x00
        //   Entry 1 : 0x3C, mask 0x00
        // -----------------------------------------------------------------
        $display("\n=== TEST 2: Exact-Match Write & Lookup ===");
        tcam_write(4'd0, 8'hA5, 8'h00);
        tcam_write(4'd1, 8'h3C, 8'h00);

        tcam_search(8'hA5);
        show_result(8'hA5);
        check_result(1'b1, 4'd0, 8'hA5, 8'd2);

        tcam_search(8'h3C);
        show_result(8'h3C);
        check_result(1'b1, 4'd1, 8'h3C, 8'd3);

        tcam_search(8'hFF);
        show_result(8'hFF);
        check_result(1'b0, 4'h0, 8'hFF, 8'd4);

        // -----------------------------------------------------------------
        // TEST 3: Ternary (don't-care) match
        //   Entry 2 : data=0xA0, mask=0x0F  → matches 1010_xxxx
        // -----------------------------------------------------------------
        $display("\n=== TEST 3: Ternary / Don't-Care Match ===");
        tcam_write(4'd2, 8'hA0, 8'h0F);

        tcam_search(8'hA3);   // 1010_0011 → hits entry 2
        show_result(8'hA3);
        check_result(1'b1, 4'd2, 8'hA3, 8'd5);

        tcam_search(8'hAF);   // 1010_1111 → hits entry 2
        show_result(8'hAF);
        check_result(1'b1, 4'd2, 8'hAF, 8'd6);

        tcam_search(8'hA5);   // hits entry 0 (exact) AND entry 2 (ternary)
        show_result(8'hA5);   // priority: entry 0 wins
        check_result(1'b1, 4'd0, 8'hA5, 8'd7);

        tcam_search(8'hB3);   // 1011_xxxx ≠ 1010_xxxx → MISS
        show_result(8'hB3);
        check_result(1'b0, 4'h0, 8'hB3, 8'd8);

        // -----------------------------------------------------------------
        // TEST 4: Priority resolution
        //   Entry 3 and Entry 4 both hold 0xF0 / mask 0x0F  → 1111_xxxx
        //   Search 0xF7 → both hit; entry 3 must win
        // -----------------------------------------------------------------
        $display("\n=== TEST 4: Priority Resolution ===");
        tcam_write(4'd3, 8'hF0, 8'h0F);
        tcam_write(4'd4, 8'hF0, 8'h0F);

        tcam_search(8'hF7);
        show_result(8'hF7);
        check_result(1'b1, 4'd3, 8'hF7, 8'd9);

        // -----------------------------------------------------------------
        // TEST 5: Miss
        // -----------------------------------------------------------------
        $display("\n=== TEST 5: Miss (Key Not in TCAM) ===");
        tcam_search(8'h00);
        show_result(8'h00);
        check_result(1'b0, 4'h0, 8'h00, 8'd10);

        tcam_search(8'h55);
        show_result(8'h55);
        check_result(1'b0, 4'h0, 8'h55, 8'd11);

        // -----------------------------------------------------------------
        // TEST 6: Overwrite entry 1 (0x3C→0x55)
        // -----------------------------------------------------------------
        $display("\n=== TEST 6: Overwrite Existing Entry ===");
        tcam_search(8'h3C);
        show_result(8'h3C);
        check_result(1'b1, 4'd1, 8'h3C, 8'd12);

        tcam_write(4'd1, 8'h55, 8'h00);

        tcam_search(8'h3C);
        show_result(8'h3C);
        check_result(1'b0, 4'h0, 8'h3C, 8'd13);

        tcam_search(8'h55);
        show_result(8'h55);
        check_result(1'b1, 4'd1, 8'h55, 8'd14);

        // -----------------------------------------------------------------
        // TEST 7: All-don't-care wildcard entry
        //   Entry 5 : mask=0xFF → matches every key
        // -----------------------------------------------------------------
        $display("\n=== TEST 7: Wildcard Entry ===");
        tcam_write(4'd5, 8'h00, 8'hFF);

        tcam_search(8'hDE);   // nothing else matches → entry 5
        show_result(8'hDE);
        check_result(1'b1, 4'd5, 8'hDE, 8'd15);

        tcam_search(8'hA5);   // entry 0 still wins (lower index)
        show_result(8'hA5);
        check_result(1'b1, 4'd0, 8'hA5, 8'd16);

        // -----------------------------------------------------------------
        // TEST 8: Multiple entries — explicit writes (no for-loop)
        //   Overwrite entry 5 with specific value, then write entries 6-15
        // -----------------------------------------------------------------
        $display("\n=== TEST 8: Multi-Entry Search ===");
        tcam_write(4'd5,  8'hCA, 8'h00);   // 0xCA exact
        tcam_write(4'd6,  8'h0C, 8'h00);   // 6*2  = 12 = 0x0C
        tcam_write(4'd7,  8'h0E, 8'h00);   // 7*2  = 14 = 0x0E
        tcam_write(4'd8,  8'h10, 8'h00);   // 8*2  = 16 = 0x10
        tcam_write(4'd9,  8'h12, 8'h00);   // 9*2  = 18 = 0x12
        tcam_write(4'd10, 8'h14, 8'h00);   // 10*2 = 20 = 0x14
        tcam_write(4'd11, 8'h16, 8'h00);   // 11*2 = 22 = 0x16
        tcam_write(4'd12, 8'h18, 8'h00);   // 12*2 = 24 = 0x18
        tcam_write(4'd13, 8'h1A, 8'h00);   // 13*2 = 26 = 0x1A
        tcam_write(4'd14, 8'h1C, 8'h00);   // 14*2 = 28 = 0x1C
        tcam_write(4'd15, 8'h1E, 8'h00);   // 15*2 = 30 = 0x1E

        tcam_search(8'hCA);   // entry 5
        show_result(8'hCA);
        check_result(1'b1, 4'd5, 8'hCA, 8'd17);

        tcam_search(8'h0C);   // entry 6
        show_result(8'h0C);
        check_result(1'b1, 4'd6, 8'h0C, 8'd18);

        tcam_search(8'h1E);   // entry 15
        show_result(8'h1E);
        check_result(1'b1, 4'd15, 8'h1E, 8'd19);

        tcam_search(8'h01);   // odd key — misses all even-pattern entries
        show_result(8'h01);
        check_result(1'b0, 4'h0, 8'h01, 8'd20);

        $display("\n=== SIMULATION COMPLETE ===\n");
        $finish;
    end

    // =========================================================================
    // Timeout watchdog
    // =========================================================================
    initial begin
        #50000;
        $display("[TIMEOUT] 50 us exceeded.");
        $finish;
    end

endmodule
