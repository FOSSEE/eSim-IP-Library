`timescale 1ns/1ps

// Self-checking testbench for the two-device serial JTAG chain (jtag_chain_top).
// Chain topology:
//   External TDI -> u_dev0 (DEV0_IDCODE=32'h12345679) -> u_dev1 (DEV1_IDCODE=32'h2468ACE1) -> External TDO
module tb_jtag_chain_top;

    localparam TCK_HALF=10;

    localparam [3:0] S_TLR=4'd0;
    localparam [3:0] S_RTI=4'd1;
    localparam [3:0] S_SEL_DR=4'd2;
    localparam [3:0] S_CAP_DR=4'd3;
    localparam [3:0] S_SHIFT_DR=4'd4;
    localparam [3:0] S_EXIT1_DR=4'd5;
    localparam [3:0] S_PAUSE_DR=4'd6;
    localparam [3:0] S_EXIT2_DR=4'd7;
    localparam [3:0] S_UPDATE_DR=4'd8;
    localparam [3:0] S_SEL_IR=4'd9;
    localparam [3:0] S_CAP_IR=4'd10;
    localparam [3:0] S_SHIFT_IR=4'd11;
    localparam [3:0] S_EXIT1_IR=4'd12;
    localparam [3:0] S_PAUSE_IR=4'd13;
    localparam [3:0] S_EXIT2_IR=4'd14;
    localparam [3:0] S_UPDATE_IR=4'd15;

    localparam [3:0] IR_IDCODE=4'b0001;
    localparam [3:0] IR_BYPASS=4'b1111;
    localparam [3:0] IR_UNSUPP=4'b0110;

    localparam [31:0] IDCODE_DEV0=32'h12345679;
    localparam [31:0] IDCODE_DEV1=32'h2468ACE1;

    reg TCK;
    reg TMS;
    reg TDI;
    reg TRST_N;
    wire TDO;
    wire TDO_EN;

    integer total_checks;
    integer pass_count;
    integer fail_count;

    jtag_chain_top #(
        .IR_WIDTH(4),
        .DEV0_IDCODE_INST(IR_IDCODE),
        .DEV1_IDCODE_INST(IR_IDCODE),
        .DEV0_IDCODE(IDCODE_DEV0),
        .DEV1_IDCODE(IDCODE_DEV1)
    ) u_dut(
        .TCK(TCK),
        .TMS(TMS),
        .TDI(TDI),
        .TRST_N(TRST_N),
        .TDO(TDO),
        .TDO_EN(TDO_EN)
    );

    // 50 MHz TCK clock
    initial begin
        TCK=1'b0;
        forever #TCK_HALF TCK=~TCK;
    end

    task check_cond;
        input cond;
        input [8*80-1:0] msg;
        begin
            total_checks=total_checks+1;
            if (cond) begin
                pass_count=pass_count+1;
            end else begin
                fail_count=fail_count+1;
                $display("[FAIL] @%0t ns: %0s", $time, msg);
            end
        end
    endtask

    task jtag_tick;
        input tms_in;
        input tdi_in;
        output tdo_samp;
        output tdo_en_samp;
        begin
            @(negedge TCK);
            #1;
            TMS=tms_in;
            TDI=tdi_in;
            @(posedge TCK);
            tdo_samp=TDO;
            tdo_en_samp=TDO_EN;
            #1;
        end
    endtask

    task tms_reset;
        integer k;
        reg tdo_s;
        reg en_s;
        begin
            for (k=0; k<5; k=k+1) begin
                jtag_tick(1'b1, 1'b0, tdo_s, en_s);
            end
        end
    endtask

    // Shift 8-bit IR across both devices:
    // ir_dev1 enters TDI first (bits [3:0]) so it ends in u_dev1 (near TDO),
    // ir_dev0 enters TDI second (bits [7:4]) so it stays in u_dev0 (near TDI).
    task chain_load_ir;
        input [3:0] ir_dev0;
        input [3:0] ir_dev1;
        output [7:0] cap_ir_chain;
        reg [7:0] shift_vec;
        integer i;
        reg tdo_s;
        reg en_s;
        begin
            shift_vec={ir_dev0, ir_dev1};
            // Assume starting in RUN_TEST_IDLE
            jtag_tick(1'b1, 1'b0, tdo_s, en_s); // SELECT_DR_SCAN
            jtag_tick(1'b1, 1'b0, tdo_s, en_s); // SELECT_IR_SCAN
            jtag_tick(1'b0, 1'b0, tdo_s, en_s); // CAPTURE_IR
            jtag_tick(1'b0, 1'b0, tdo_s, en_s); // SHIFT_IR
            check_cond(u_dut.u_dev0.TAP_STATE_DEBUG===S_SHIFT_IR&&
                       u_dut.u_dev1.TAP_STATE_DEBUG===S_SHIFT_IR,
                       "Both devices enter SHIFT_IR simultaneously");

            for (i=0; i<8; i=i+1) begin
                jtag_tick((i==7)?1'b1:1'b0, shift_vec[i], tdo_s, en_s);
                check_cond(en_s===1'b1, "TDO_EN=1 during 8-bit chain SHIFT_IR");
                cap_ir_chain[i]=tdo_s;
            end
            jtag_tick(1'b1, 1'b0, tdo_s, en_s); // UPDATE_IR
            check_cond(en_s===1'b0, "TDO_EN=0 in EXIT1_IR->UPDATE_IR");
            jtag_tick(1'b0, 1'b0, tdo_s, en_s); // RUN_TEST_IDLE
        end
    endtask

    // Generic DR scan up to 80 bits from RUN_TEST_IDLE and return to RUN_TEST_IDLE
    task chain_scan_dr;
        input integer nbits;
        input [79:0] tdi_vec;
        output [79:0] tdo_vec;
        integer i;
        reg tdo_s;
        reg en_s;
        begin
            tdo_vec=80'd0;
            jtag_tick(1'b1, 1'b0, tdo_s, en_s); // SELECT_DR_SCAN
            jtag_tick(1'b0, 1'b0, tdo_s, en_s); // CAPTURE_DR
            jtag_tick(1'b0, 1'b0, tdo_s, en_s); // SHIFT_DR
            for (i=0; i<nbits; i=i+1) begin
                jtag_tick((i==nbits-1)?1'b1:1'b0, tdi_vec[i], tdo_s, en_s);
                check_cond(en_s===1'b1, "TDO_EN=1 during chain SHIFT_DR");
                tdo_vec[i]=tdo_s;
            end
            jtag_tick(1'b1, 1'b0, tdo_s, en_s); // UPDATE_DR
            check_cond(en_s===1'b0, "TDO_EN=0 outside SHIFT_DR");
            jtag_tick(1'b0, 1'b0, tdo_s, en_s); // RUN_TEST_IDLE
        end
    endtask

    reg [7:0] cap_ir8;
    reg [79:0] dr_in;
    reg [79:0] dr_out;
    reg [7:0] ir_pause_vec;
    reg tdo_s;
    reg en_s;
    integer idx;

    initial begin
        $dumpfile("waveforms/tb_jtag_chain_top.vcd");
        $dumpvars(0, tb_jtag_chain_top);

        total_checks=0;
        pass_count=0;
        fail_count=0;

        TMS=1'b1;
        TDI=1'b0;
        TRST_N=1'b0;

        // ------------------------------------------------------------------
        // TEST 1: Reset both devices via TRST_N
        // ------------------------------------------------------------------
        $display("--- TEST 1: Reset both devices via TRST_N ---");
        #5;
        check_cond(u_dut.u_dev0.TAP_STATE_DEBUG===S_TLR&&
                   u_dut.u_dev1.TAP_STATE_DEBUG===S_TLR,
                   "Both devices start in TEST_LOGIC_RESET");
        check_cond(u_dut.u_dev0.ACTIVE_IR_DEBUG===IR_IDCODE&&
                   u_dut.u_dev1.ACTIVE_IR_DEBUG===IR_IDCODE,
                   "Both devices initialize active IR to IDCODE");
        check_cond(TDO===1'b0&&TDO_EN===1'b0, "External TDO and TDO_EN idle on reset");

        @(negedge TCK);
        #1;
        TRST_N=1'b1;
        jtag_tick(1'b0, 1'b0, tdo_s, en_s); // TLR -> RTI

        // ------------------------------------------------------------------
        // TEST 2: Load BYPASS into both devices & verify 2-bit chain latency
        // ------------------------------------------------------------------
        $display("--- TEST 2: Two-device BYPASS & 2-bit latency verification ---");
        chain_load_ir(IR_BYPASS, IR_BYPASS, cap_ir8);
        check_cond(cap_ir8===8'b0001_0001, "8-bit Capture-IR shifts out {4'b0001, 4'b0001}");
        check_cond(u_dut.u_dev0.ACTIVE_IR_DEBUG===IR_BYPASS&&
                   u_dut.u_dev1.ACTIVE_IR_DEBUG===IR_BYPASS,
                   "Both devices latch BYPASS instruction");

        // Shift 12 bits: 10-bit test pattern + 2 flush bits
        // Expected out: bits [1:0] = 2'b00 (captured 0 from dev1 and dev0),
        //               bits [11:2] = 10'b10_1101_0110
        dr_in=80'd0;
        dr_in[9:0]=10'b10_1101_0110;
        chain_scan_dr(12, dr_in, dr_out);
        check_cond(dr_out[1:0]===2'b00, "Both BYPASS registers capture 0");
        check_cond(dr_out[11:2]===10'b10_1101_0110, "Exact 2-bit total BYPASS chain latency");

        // ------------------------------------------------------------------
        // TEST 3: Load IDCODE into both devices & verify 64-bit serial order
        // ------------------------------------------------------------------
        $display("--- TEST 3: Two-device IDCODE readout (64-bit order + 16-bit flush) ---");
        chain_load_ir(IR_IDCODE, IR_IDCODE, cap_ir8);
        check_cond(u_dut.u_dev0.ACTIVE_IR_DEBUG===IR_IDCODE&&
                   u_dut.u_dev1.ACTIVE_IR_DEBUG===IR_IDCODE,
                   "Both devices latch IDCODE instruction");

        dr_in=80'd0;
        dr_in[15:0]=16'hA55A;
        chain_scan_dr(80, dr_in, dr_out);
        check_cond(dr_out[31:0]===IDCODE_DEV1, "First 32 bits out equal DEV1_IDCODE (32'h2468ACE1)");
        check_cond(dr_out[63:32]===IDCODE_DEV0, "Next 32 bits out equal DEV0_IDCODE (32'h12345679)");
        check_cond(dr_out[79:64]===16'hA55A, "Marker pattern propagates across 64-bit chain");

        // ------------------------------------------------------------------
        // TEST 4: Mixed mode: dev0 = BYPASS, dev1 = IDCODE (33-bit DR chain)
        // ------------------------------------------------------------------
        $display("--- TEST 4: Mixed mode dev0=BYPASS, dev1=IDCODE (33-bit scan path) ---");
        chain_load_ir(IR_BYPASS, IR_IDCODE, cap_ir8);
        check_cond(u_dut.u_dev0.ACTIVE_IR_DEBUG===IR_BYPASS&&
                   u_dut.u_dev1.ACTIVE_IR_DEBUG===IR_IDCODE,
                   "Asymmetric IR: dev0=BYPASS, dev1=IDCODE");

        // Shift 33 + 8 = 41 bits:
        // bits [31:0]  = IDCODE_DEV1
        // bit  [32]    = 0 (dev0 BYPASS captured 0)
        // bits [40:33] = 8'hC3 (input marker shifted across dev0->dev1 boundary!)
        dr_in=80'd0;
        dr_in[7:0]=8'hC3;
        chain_scan_dr(41, dr_in, dr_out);
        check_cond(dr_out[31:0]===IDCODE_DEV1, "33-bit mixed scan: bits [31:0] = DEV1_IDCODE");
        check_cond(dr_out[32]===1'b0, "33-bit mixed scan: bit [32] = dev0 BYPASS capture 0");
        check_cond(dr_out[40:33]===8'hC3, "33-bit mixed scan: 8-bit marker crosses dev0->dev1 boundary");

        // ------------------------------------------------------------------
        // TEST 5: Reverse mixed mode: dev0 = IDCODE, dev1 = BYPASS (33-bit DR chain)
        //         Also verify unsupported instruction on dev1 falls back to BYPASS
        // ------------------------------------------------------------------
        $display("--- TEST 5: Reverse mixed mode dev0=IDCODE, dev1=BYPASS & unsupported IR ---");
        chain_load_ir(IR_IDCODE, IR_UNSUPP, cap_ir8);
        check_cond(u_dut.u_dev0.ACTIVE_IR_DEBUG===IR_IDCODE&&
                   u_dut.u_dev1.ACTIVE_IR_DEBUG===IR_UNSUPP,
                   "Asymmetric IR: dev0=IDCODE, dev1=unsupported (4'b0110)");

        // Shift 41 bits:
        // bit  [0]     = 0 (dev1 BYPASS capture)
        // bits [32:1]  = IDCODE_DEV0
        // bits [40:33] = 8'h3C
        dr_in=80'd0;
        dr_in[7:0]=8'h3C;
        chain_scan_dr(41, dr_in, dr_out);
        check_cond(dr_out[0]===1'b0, "Reverse 33-bit scan: bit [0] = dev1 BYPASS capture 0");
        check_cond(dr_out[32:1]===IDCODE_DEV0, "Reverse 33-bit scan: bits [32:1] = DEV0_IDCODE");
        check_cond(dr_out[40:33]===8'h3C, "Reverse 33-bit scan: marker crosses dev0->dev1 boundary");

        // ------------------------------------------------------------------
        // TEST 6: Pause-IR and Pause-DR across the two-device chain
        // ------------------------------------------------------------------
        $display("--- TEST 6: Pause-IR and Pause-DR across two-device chain ---");
        // Load dev0=IDCODE, dev1=BYPASS using Pause-IR after 3 bits (crossing device boundary after resume!)
        ir_pause_vec={IR_IDCODE, IR_BYPASS};
        jtag_tick(1'b1, 1'b0, tdo_s, en_s); // SELECT_DR_SCAN
        jtag_tick(1'b1, 1'b0, tdo_s, en_s); // SELECT_IR_SCAN
        jtag_tick(1'b0, 1'b0, tdo_s, en_s); // CAPTURE_IR
        jtag_tick(1'b0, 1'b0, tdo_s, en_s); // SHIFT_IR

        for (idx=0; idx<3; idx=idx+1) begin
            jtag_tick((idx==2)?1'b1:1'b0, ir_pause_vec[idx], tdo_s, en_s);
            check_cond(en_s===1'b1, "TDO_EN=1 on first 3 IR bits");
            cap_ir8[idx]=tdo_s;
        end
        jtag_tick(1'b0, 1'b0, tdo_s, en_s); // EXIT1_IR -> PAUSE_IR
        for (idx=0; idx<4; idx=idx+1) begin
            jtag_tick(1'b0, 1'b1, tdo_s, en_s); // Hold in PAUSE_IR
            check_cond(u_dut.u_dev0.TAP_STATE_DEBUG===S_PAUSE_IR&&
                       u_dut.u_dev1.TAP_STATE_DEBUG===S_PAUSE_IR,
                       "Both devices hold in PAUSE_IR");
            check_cond(en_s===1'b0&&tdo_s===1'b0, "TDO/TDO_EN=0 during PAUSE_IR");
        end
        jtag_tick(1'b1, 1'b0, tdo_s, en_s); // EXIT2_IR
        jtag_tick(1'b0, 1'b0, tdo_s, en_s); // SHIFT_IR (resume)
        for (idx=3; idx<8; idx=idx+1) begin
            jtag_tick((idx==7)?1'b1:1'b0, ir_pause_vec[idx], tdo_s, en_s);
            check_cond(en_s===1'b1, "TDO_EN=1 on resumed 5 IR bits");
            cap_ir8[idx]=tdo_s;
        end
        jtag_tick(1'b1, 1'b0, tdo_s, en_s); // UPDATE_IR
        jtag_tick(1'b0, 1'b0, tdo_s, en_s); // RUN_TEST_IDLE
        check_cond(cap_ir8===8'b0001_0001, "Paused 8-bit IR scan captured {4'b0001, 4'b0001}");
        check_cond(u_dut.u_dev0.ACTIVE_IR_DEBUG===IR_IDCODE&&
                   u_dut.u_dev1.ACTIVE_IR_DEBUG===IR_BYPASS,
                   "Pause-IR/resume updated dev0=IDCODE, dev1=BYPASS");

        // Now Pause-DR partway through the 33-bit scan (pause at bit 19, resume remaining 22 bits)
        dr_in=80'd0;
        dr_in[7:0]=8'h5E;
        dr_out=80'd0;
        jtag_tick(1'b1, 1'b0, tdo_s, en_s); // SELECT_DR_SCAN
        jtag_tick(1'b0, 1'b0, tdo_s, en_s); // CAPTURE_DR
        jtag_tick(1'b0, 1'b0, tdo_s, en_s); // SHIFT_DR
        for (idx=0; idx<20; idx=idx+1) begin
            jtag_tick((idx==19)?1'b1:1'b0, dr_in[idx], tdo_s, en_s);
            check_cond(en_s===1'b1, "TDO_EN=1 on first 20 DR bits");
            dr_out[idx]=tdo_s;
        end
        jtag_tick(1'b0, 1'b0, tdo_s, en_s); // EXIT1_DR -> PAUSE_DR
        for (idx=0; idx<4; idx=idx+1) begin
            jtag_tick(1'b0, 1'b1, tdo_s, en_s);
            check_cond(u_dut.u_dev0.TAP_STATE_DEBUG===S_PAUSE_DR&&
                       u_dut.u_dev1.TAP_STATE_DEBUG===S_PAUSE_DR,
                       "Both devices hold in PAUSE_DR");
            check_cond(en_s===1'b0&&tdo_s===1'b0, "TDO/TDO_EN=0 during PAUSE_DR");
        end
        jtag_tick(1'b1, 1'b0, tdo_s, en_s); // EXIT2_DR
        jtag_tick(1'b0, 1'b0, tdo_s, en_s); // SHIFT_DR (resume)
        for (idx=20; idx<41; idx=idx+1) begin
            jtag_tick((idx==40)?1'b1:1'b0, dr_in[idx], tdo_s, en_s);
            check_cond(en_s===1'b1, "TDO_EN=1 on resumed 21 DR bits");
            dr_out[idx]=tdo_s;
        end
        jtag_tick(1'b1, 1'b0, tdo_s, en_s); // UPDATE_DR
        jtag_tick(1'b0, 1'b0, tdo_s, en_s); // RUN_TEST_IDLE
        check_cond(dr_out[0]===1'b0&&dr_out[32:1]===IDCODE_DEV0&&dr_out[40:33]===8'h5E,
                   "Pause-DR/resume preserved exact 33-bit chain data and 8-bit marker");

        // ------------------------------------------------------------------
        // TEST 7: TMS-based reset from active scan state restores IDCODE
        // ------------------------------------------------------------------
        $display("--- TEST 7: TMS-based 5-cycle reset on chain ---");
        chain_load_ir(IR_BYPASS, IR_BYPASS, cap_ir8);
        check_cond(u_dut.u_dev0.ACTIVE_IR_DEBUG===IR_BYPASS&&
                   u_dut.u_dev1.ACTIVE_IR_DEBUG===IR_BYPASS,
                   "Both devices in BYPASS before TMS reset");

        // Enter SHIFT_DR then trigger 5x TMS=1 reset directly from SHIFT_DR
        jtag_tick(1'b1, 1'b0, tdo_s, en_s); // SELECT_DR_SCAN
        jtag_tick(1'b0, 1'b0, tdo_s, en_s); // CAPTURE_DR
        jtag_tick(1'b0, 1'b0, tdo_s, en_s); // SHIFT_DR
        tms_reset();
        check_cond(u_dut.u_dev0.TAP_STATE_DEBUG===S_TLR&&
                   u_dut.u_dev1.TAP_STATE_DEBUG===S_TLR,
                   "5x TMS=1 resets both TAP FSMs to TEST_LOGIC_RESET");
        check_cond(u_dut.u_dev0.ACTIVE_IR_DEBUG===IR_IDCODE&&
                   u_dut.u_dev1.ACTIVE_IR_DEBUG===IR_IDCODE,
                   "TMS reset restores IDCODE in both devices");
        check_cond(TDO===1'b0&&TDO_EN===1'b0, "TDO/TDO_EN cleared after chain TMS reset");

        // Exit to RTI and directly verify both IDCODEs without IR scan
        jtag_tick(1'b0, 1'b0, tdo_s, en_s); // TLR -> RTI
        dr_in=80'd0;
        chain_scan_dr(64, dr_in, dr_out);
        check_cond(dr_out[31:0]===IDCODE_DEV1&&dr_out[63:32]===IDCODE_DEV0,
                   "Post-TMS-reset DR scan reads [DEV0_IDCODE, DEV1_IDCODE]");

        // ------------------------------------------------------------------
        // Final Summary
        // ------------------------------------------------------------------
        $display("============================================================");
        $display("TB2 SUMMARY (tb_jtag_chain_top)");
        $display("  Total Checks : %0d", total_checks);
        $display("  Passed       : %0d", pass_count);
        $display("  Failed       : %0d", fail_count);
        if (fail_count==0) begin
            $display("  RESULT       : ALL TESTS PASSED");
        end else begin
            $display("  RESULT       : FAILURES DETECTED");
        end
        $display("============================================================");

        $finish;
    end

endmodule
