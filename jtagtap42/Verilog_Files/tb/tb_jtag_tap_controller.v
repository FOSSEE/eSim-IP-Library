`timescale 1ns/1ps

// Self-checking testbench for jtag_tap_fsm and jtag_tap_controller.
// Tests default 4-bit IR controller (IDCODE = 32'h12345679) and an auxiliary
// 5-bit IR parameterized controller instance.
module tb_jtag_tap_controller;

    localparam TCK_HALF=10;

    // 16 TAP FSM state codes matching jtag_tap_fsm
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

    localparam [3:0] IR4_IDCODE=4'b0001;
    localparam [3:0] IR4_BYPASS=4'b1111;
    localparam [3:0] IR4_UNSUPP=4'b0101;
    localparam [31:0] DEF_IDCODE=32'h12345679;

    localparam [4:0] IR5_IDCODE=5'b01010;
    localparam [4:0] IR5_BYPASS=5'b11111;
    localparam [4:0] IR5_UNSUPP=5'b10101;
    localparam [31:0] ALT_IDCODE=32'hCAFEBAB1;

    // Shared clock
    reg TCK;

    // Primary DUT signals (4-bit IR, default parameters)
    reg TMS;
    reg TDI;
    reg TRST_N;
    wire TDO;
    wire TDO_EN;
    wire [3:0] TAP_STATE_DEBUG;
    wire [3:0] ACTIVE_IR_DEBUG;

    // Secondary parameterized DUT signals (5-bit IR, custom opcodes/IDCODE)
    reg TMS_5;
    reg TDI_5;
    reg TRST_N_5;
    wire TDO_5;
    wire TDO_EN_5;
    wire [3:0] TAP_STATE_DEBUG_5;
    wire [4:0] ACTIVE_IR_DEBUG_5;

    // Test accounting
    integer total_checks;
    integer pass_count;
    integer fail_count;
    reg [15:0] visited_states;

    jtag_tap_controller u_dut(
        .TCK(TCK),
        .TMS(TMS),
        .TDI(TDI),
        .TRST_N(TRST_N),
        .TDO(TDO),
        .TDO_EN(TDO_EN),
        .TAP_STATE_DEBUG(TAP_STATE_DEBUG),
        .ACTIVE_IR_DEBUG(ACTIVE_IR_DEBUG)
    );

    jtag_tap_controller #(
        .IR_WIDTH(5),
        .IDCODE_INST(IR5_IDCODE),
        .IDCODE_VAL(ALT_IDCODE)
    ) u_dut_ir5(
        .TCK(TCK),
        .TMS(TMS_5),
        .TDI(TDI_5),
        .TRST_N(TRST_N_5),
        .TDO(TDO_5),
        .TDO_EN(TDO_EN_5),
        .TAP_STATE_DEBUG(TAP_STATE_DEBUG_5),
        .ACTIVE_IR_DEBUG(ACTIVE_IR_DEBUG_5)
    );

    // 50 MHz TCK clock generation
    initial begin
        TCK=1'b0;
        forever #TCK_HALF TCK=~TCK;
    end

    // Self-checking assertion helper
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

    // Drive TMS/TDI safely after falling edge; sample falling-edge TDO at rising edge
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
            visited_states[TAP_STATE_DEBUG]=1'b1;
        end
    endtask

    // Same helper for 5-bit parameterized DUT
    task jtag_tick_5;
        input tms_in;
        input tdi_in;
        output tdo_samp;
        output tdo_en_samp;
        begin
            @(negedge TCK);
            #1;
            TMS_5=tms_in;
            TDI_5=tdi_in;
            @(posedge TCK);
            tdo_samp=TDO_5;
            tdo_en_samp=TDO_EN_5;
            #1;
        end
    endtask

    // Step and verify exact expected TAP state and TDO_EN during the cycle
    task step_expect_state;
        input tms_in;
        input tdi_in;
        input [3:0] exp_state;
        input exp_tdo_en;
        input [8*48-1:0] label;
        reg tdo_s;
        reg en_s;
        begin
            jtag_tick(tms_in, tdi_in, tdo_s, en_s);
            if (TAP_STATE_DEBUG!==exp_state||en_s!==exp_tdo_en) begin
                $display("[FAIL] %0s: got state=%0d tdo_en=%b, exp state=%0d tdo_en=%b",
                         label, TAP_STATE_DEBUG, en_s, exp_state, exp_tdo_en);
                total_checks=total_checks+1;
                fail_count=fail_count+1;
            end else begin
                total_checks=total_checks+1;
                pass_count=pass_count+1;
            end
        end
    endtask

    // 5 consecutive TMS=1 clocks guarantee return to TEST_LOGIC_RESET from any state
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

    // Navigate from RUN_TEST_IDLE through IR scan (no pause), checking Capture-IR
    task load_ir_4;
        input [3:0] ir_in;
        output [3:0] ir_cap_out;
        integer i;
        reg tdo_s;
        reg en_s;
        begin
            // RTI -> SELECT_DR_SCAN -> SELECT_IR_SCAN -> CAPTURE_IR -> SHIFT_IR
            step_expect_state(1'b1, 1'b0, S_SEL_DR, 1'b0, "IR: RTI->SEL_DR");
            step_expect_state(1'b1, 1'b0, S_SEL_IR, 1'b0, "IR: SEL_DR->SEL_IR");
            step_expect_state(1'b0, 1'b0, S_CAP_IR, 1'b0, "IR: SEL_IR->CAP_IR");
            step_expect_state(1'b0, 1'b0, S_SHIFT_IR, 1'b0, "IR: CAP_IR->SHIFT_IR");

            for (i=0; i<4; i=i+1) begin
                jtag_tick((i==3)?1'b1:1'b0, ir_in[i], tdo_s, en_s);
                check_cond(en_s===1'b1, "TDO_EN must be 1 during SHIFT_IR");
                ir_cap_out[i]=tdo_s;
            end
            check_cond(TAP_STATE_DEBUG===S_EXIT1_IR, "IR last bit enters EXIT1_IR");
            step_expect_state(1'b1, 1'b0, S_UPDATE_IR, 1'b0, "IR: EXIT1_IR->UPDATE_IR");
            step_expect_state(1'b0, 1'b0, S_RTI, 1'b0, "IR: UPDATE_IR->RTI");
        end
    endtask

    // Navigate from RUN_TEST_IDLE to CAPTURE_DR -> SHIFT_DR, shift N bits, return to RTI
    task scan_dr_32;
        input [31:0] dr_in;
        output [31:0] dr_out;
        integer i;
        reg tdo_s;
        reg en_s;
        begin
            step_expect_state(1'b1, 1'b0, S_SEL_DR, 1'b0, "DR32: RTI->SEL_DR");
            step_expect_state(1'b0, 1'b0, S_CAP_DR, 1'b0, "DR32: SEL_DR->CAP_DR");
            step_expect_state(1'b0, 1'b0, S_SHIFT_DR, 1'b0, "DR32: CAP_DR->SHIFT_DR");

            for (i=0; i<32; i=i+1) begin
                jtag_tick((i==31)?1'b1:1'b0, dr_in[i], tdo_s, en_s);
                check_cond(en_s===1'b1, "TDO_EN must be 1 during SHIFT_DR");
                dr_out[i]=tdo_s;
            end
            check_cond(TAP_STATE_DEBUG===S_EXIT1_DR, "DR32 last bit enters EXIT1_DR");
            step_expect_state(1'b1, 1'b0, S_UPDATE_DR, 1'b0, "DR32: EXIT1_DR->UPDATE_DR");
            step_expect_state(1'b0, 1'b0, S_RTI, 1'b0, "DR32: UPDATE_DR->RTI");
        end
    endtask

    // Shift N bits through 1-bit BYPASS (N<=16) starting from RTI, return to RTI
    task scan_bypass_stream;
        input integer nbits;
        input [15:0] tdi_vec;
        output [15:0] tdo_vec;
        integer i;
        reg tdo_s;
        reg en_s;
        begin
            tdo_vec=16'h0000;
            step_expect_state(1'b1, 1'b0, S_SEL_DR, 1'b0, "BYP: RTI->SEL_DR");
            step_expect_state(1'b0, 1'b0, S_CAP_DR, 1'b0, "BYP: SEL_DR->CAP_DR");
            step_expect_state(1'b0, 1'b0, S_SHIFT_DR, 1'b0, "BYP: CAP_DR->SHIFT_DR");

            for (i=0; i<nbits; i=i+1) begin
                jtag_tick((i==nbits-1)?1'b1:1'b0, tdi_vec[i], tdo_s, en_s);
                check_cond(en_s===1'b1, "TDO_EN must be 1 during BYPASS SHIFT_DR");
                tdo_vec[i]=tdo_s;
            end
            check_cond(TAP_STATE_DEBUG===S_EXIT1_DR, "BYP last bit enters EXIT1_DR");
            step_expect_state(1'b1, 1'b0, S_UPDATE_DR, 1'b0, "BYP: EXIT1_DR->UPDATE_DR");
            step_expect_state(1'b0, 1'b0, S_RTI, 1'b0, "BYP: UPDATE_DR->RTI");
        end
    endtask

    // Helper: reach a given state from TEST_LOGIC_RESET cleanly for reset tests
    task goto_state_from_tlr;
        input [3:0] target;
        reg tdo_s;
        reg en_s;
        begin
            case (target)
                S_TLR: ;
                S_RTI: begin jtag_tick(0, 0, tdo_s, en_s); end
                S_SEL_DR: begin jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); end
                S_CAP_DR: begin jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); end
                S_SHIFT_DR: begin jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); end
                S_EXIT1_DR: begin jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); end
                S_PAUSE_DR: begin jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); end
                S_EXIT2_DR: begin jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); end
                S_UPDATE_DR: begin jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); end
                S_SEL_IR: begin jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); end
                S_CAP_IR: begin jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); end
                S_SHIFT_IR: begin jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); end
                S_EXIT1_IR: begin jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); end
                S_PAUSE_IR: begin jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); end
                S_EXIT2_IR: begin jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); end
                S_UPDATE_IR: begin jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(0, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); jtag_tick(1, 0, tdo_s, en_s); end
                default: ;
            endcase
        end
    endtask

    reg [3:0] cap_ir;
    reg [31:0] cap_id;
    reg [15:0] byp_out;
    reg [15:0] byp_in;
    reg [4:0] cap_ir5;
    reg [31:0] cap_id5;
    reg [7:0] byp5_out;
    reg tdo_s;
    reg en_s;
    integer idx;

    initial begin
        $dumpfile("waveforms/tb_jtag_tap_controller.vcd");
        $dumpvars(0, tb_jtag_tap_controller);

        total_checks=0;
        pass_count=0;
        fail_count=0;
        visited_states=16'h0000;

        TMS=1'b1;
        TDI=1'b0;
        TRST_N=1'b0;
        TMS_5=1'b1;
        TDI_5=1'b0;
        TRST_N_5=1'b0;

        // ------------------------------------------------------------------
        // TEST 1: Asynchronous TRST_N reset and release
        // ------------------------------------------------------------------
        #5;
        check_cond(TAP_STATE_DEBUG===S_TLR, "Async TRST_N enters TEST_LOGIC_RESET");
        check_cond(ACTIVE_IR_DEBUG===IR4_IDCODE, "Async TRST_N loads IDCODE into active IR");
        check_cond(TDO===1'b0&&TDO_EN===1'b0, "Async TRST_N clears TDO and TDO_EN");
        visited_states[TAP_STATE_DEBUG]=1'b1;

        @(negedge TCK);
        #1;
        TRST_N=1'b1;
        TRST_N_5=1'b1;

        // ------------------------------------------------------------------
        // TEST 2: All 16 FSM states & all 32 TMS=0/1 transitions
        // ------------------------------------------------------------------
        $display("--- TEST 2: Exhaustive 16-state FSM and 32-edge transition walk ---");
        // S_TLR self-loop on TMS=1, then -> S_RTI on TMS=0
        step_expect_state(1'b1, 1'b0, S_TLR, 1'b0, "TLR TMS=1 -> TLR");
        step_expect_state(1'b0, 1'b0, S_RTI, 1'b0, "TLR TMS=0 -> RTI");
        // S_RTI self-loop on TMS=0, then -> S_SEL_DR
        step_expect_state(1'b0, 1'b0, S_RTI, 1'b0, "RTI TMS=0 -> RTI");
        step_expect_state(1'b1, 1'b0, S_SEL_DR, 1'b0, "RTI TMS=1 -> SEL_DR");

        // DR path with direct CAP_DR->EXIT1_DR->UPDATE_DR->SEL_DR
        step_expect_state(1'b0, 1'b0, S_CAP_DR, 1'b0, "SEL_DR TMS=0 -> CAP_DR");
        step_expect_state(1'b1, 1'b0, S_EXIT1_DR, 1'b0, "CAP_DR TMS=1 -> EXIT1_DR");
        step_expect_state(1'b1, 1'b0, S_UPDATE_DR, 1'b0, "EXIT1_DR TMS=1 -> UPDATE_DR");
        step_expect_state(1'b1, 1'b0, S_SEL_DR, 1'b0, "UPDATE_DR TMS=1 -> SEL_DR");

        // DR full loop: CAP_DR->SHIFT_DR(hold)->EXIT1_DR->PAUSE_DR(hold)->EXIT2_DR->SHIFT_DR->EXIT1_DR->PAUSE_DR->EXIT2_DR->UPDATE_DR->RTI
        step_expect_state(1'b0, 1'b0, S_CAP_DR, 1'b0, "SEL_DR->CAP_DR");
        step_expect_state(1'b0, 1'b0, S_SHIFT_DR, 1'b0, "CAP_DR->SHIFT_DR");
        step_expect_state(1'b0, 1'b0, S_SHIFT_DR, 1'b1, "SHIFT_DR TMS=0 hold");
        step_expect_state(1'b1, 1'b0, S_EXIT1_DR, 1'b1, "SHIFT_DR TMS=1 -> EXIT1_DR");
        step_expect_state(1'b0, 1'b0, S_PAUSE_DR, 1'b0, "EXIT1_DR TMS=0 -> PAUSE_DR");
        step_expect_state(1'b0, 1'b0, S_PAUSE_DR, 1'b0, "PAUSE_DR TMS=0 hold");
        step_expect_state(1'b1, 1'b0, S_EXIT2_DR, 1'b0, "PAUSE_DR TMS=1 -> EXIT2_DR");
        step_expect_state(1'b0, 1'b0, S_SHIFT_DR, 1'b0, "EXIT2_DR TMS=0 -> SHIFT_DR");
        step_expect_state(1'b1, 1'b0, S_EXIT1_DR, 1'b1, "SHIFT_DR->EXIT1_DR");
        step_expect_state(1'b0, 1'b0, S_PAUSE_DR, 1'b0, "EXIT1_DR->PAUSE_DR");
        step_expect_state(1'b1, 1'b0, S_EXIT2_DR, 1'b0, "PAUSE_DR->EXIT2_DR");
        step_expect_state(1'b1, 1'b0, S_UPDATE_DR, 1'b0, "EXIT2_DR TMS=1 -> UPDATE_DR");
        step_expect_state(1'b0, 1'b0, S_RTI, 1'b0, "UPDATE_DR TMS=0 -> RTI");

        // IR path: CAP_IR->EXIT1_IR->UPDATE_IR->SEL_DR->SEL_IR->CAP_IR->SHIFT_IR(hold)->EXIT1_IR->PAUSE_IR(hold)->EXIT2_IR->SHIFT_IR->EXIT1_IR->PAUSE_IR->EXIT2_IR->UPDATE_IR->RTI
        step_expect_state(1'b1, 1'b0, S_SEL_DR, 1'b0, "RTI->SEL_DR");
        step_expect_state(1'b1, 1'b0, S_SEL_IR, 1'b0, "SEL_DR TMS=1 -> SEL_IR");
        step_expect_state(1'b0, 1'b0, S_CAP_IR, 1'b0, "SEL_IR TMS=0 -> CAP_IR");
        step_expect_state(1'b1, 1'b0, S_EXIT1_IR, 1'b0, "CAP_IR TMS=1 -> EXIT1_IR");
        step_expect_state(1'b1, 1'b0, S_UPDATE_IR, 1'b0, "EXIT1_IR TMS=1 -> UPDATE_IR");
        step_expect_state(1'b1, 1'b0, S_SEL_DR, 1'b0, "UPDATE_IR TMS=1 -> SEL_DR");
        step_expect_state(1'b1, 1'b0, S_SEL_IR, 1'b0, "SEL_DR->SEL_IR");
        step_expect_state(1'b0, 1'b0, S_CAP_IR, 1'b0, "SEL_IR->CAP_IR");
        step_expect_state(1'b0, 1'b0, S_SHIFT_IR, 1'b0, "CAP_IR TMS=0 -> SHIFT_IR");
        step_expect_state(1'b0, 1'b0, S_SHIFT_IR, 1'b1, "SHIFT_IR TMS=0 hold");
        step_expect_state(1'b1, 1'b0, S_EXIT1_IR, 1'b1, "SHIFT_IR TMS=1 -> EXIT1_IR");
        step_expect_state(1'b0, 1'b0, S_PAUSE_IR, 1'b0, "EXIT1_IR TMS=0 -> PAUSE_IR");
        step_expect_state(1'b0, 1'b0, S_PAUSE_IR, 1'b0, "PAUSE_IR TMS=0 hold");
        step_expect_state(1'b1, 1'b0, S_EXIT2_IR, 1'b0, "PAUSE_IR TMS=1 -> EXIT2_IR");
        step_expect_state(1'b0, 1'b0, S_SHIFT_IR, 1'b0, "EXIT2_IR TMS=0 -> SHIFT_IR");
        step_expect_state(1'b1, 1'b0, S_EXIT1_IR, 1'b1, "SHIFT_IR->EXIT1_IR");
        step_expect_state(1'b0, 1'b0, S_PAUSE_IR, 1'b0, "EXIT1_IR->PAUSE_IR");
        step_expect_state(1'b1, 1'b0, S_EXIT2_IR, 1'b0, "PAUSE_IR->EXIT2_IR");
        step_expect_state(1'b1, 1'b0, S_UPDATE_IR, 1'b0, "EXIT2_IR TMS=1 -> UPDATE_IR");
        step_expect_state(1'b0, 1'b0, S_RTI, 1'b0, "UPDATE_IR TMS=0 -> RTI");

        // Verify SEL_IR TMS=1 -> TLR
        step_expect_state(1'b1, 1'b0, S_SEL_DR, 1'b0, "RTI->SEL_DR");
        step_expect_state(1'b1, 1'b0, S_SEL_IR, 1'b0, "SEL_DR->SEL_IR");
        step_expect_state(1'b1, 1'b0, S_TLR, 1'b0, "SEL_IR TMS=1 -> TLR");
        check_cond(visited_states===16'hFFFF, "All 16 TAP FSM states visited");

        // ------------------------------------------------------------------
        // TEST 3: Default IDCODE after reset (without IR scan)
        // ------------------------------------------------------------------
        $display("--- TEST 3: Reset -> RTI -> Default IDCODE readout ---");
        step_expect_state(1'b0, 1'b0, S_RTI, 1'b0, "TLR->RTI");
        scan_dr_32(32'h0000_0000, cap_id);
        check_cond(cap_id===DEF_IDCODE, "Default reset IDCODE readout equals 32'h12345679");
        check_cond(cap_id[0]===1'b1, "IDCODE LSB is set to 1");

        // ------------------------------------------------------------------
        // TEST 4: Capture-IR, Shift-IR, Update-IR -> Load BYPASS
        // ------------------------------------------------------------------
        $display("--- TEST 4: Load BYPASS instruction and verify 1-bit delay ---");
        load_ir_4(IR4_BYPASS, cap_ir);
        check_cond(cap_ir[1:0]===2'b01, "Capture-IR two LSBs equal 2'b01");
        check_cond(cap_ir===4'b0001, "Capture-IR 4-bit pattern equals 4'b0001");
        check_cond(ACTIVE_IR_DEBUG===IR4_BYPASS, "Update-IR sets active IR to BYPASS (4'b1111)");

        // Shift 9 bits through 1-bit BYPASS (8 data bits + 1 flush bit)
        // Expected out: bit 0 = captured 0, bits [8:1] = byp_in[7:0]
        byp_in=16'h00B2; // 8'b10110010 (with bit 8 = 0 flush)
        scan_bypass_stream(9, byp_in, byp_out);
        check_cond(byp_out[0]===1'b0, "BYPASS captures 0 in CAPTURE_DR");
        check_cond(byp_out[8:1]===8'hB2, "BYPASS exhibits exact 1-bit serial delay");

        // ------------------------------------------------------------------
        // TEST 5: Unsupported instruction safely treated as BYPASS
        // ------------------------------------------------------------------
        $display("--- TEST 5: Unsupported instruction fallback to BYPASS ---");
        load_ir_4(IR4_UNSUPP, cap_ir);
        check_cond(ACTIVE_IR_DEBUG===IR4_UNSUPP, "Active IR holds loaded opcode 4'b0101");
        byp_in=16'h005A;
        scan_bypass_stream(9, byp_in, byp_out);
        check_cond(byp_out[0]===1'b0&&byp_out[8:1]===8'h5A,
                   "Unsupported instruction safely selects 1-bit BYPASS");

        // ------------------------------------------------------------------
        // TEST 6: Pause-IR and resume, then complete 32-bit IDCODE with Pause-DR
        // ------------------------------------------------------------------
        $display("--- TEST 6: Pause-IR/Resume and Pause-DR/Resume during IDCODE ---");
        // Enter IR scan to load IDCODE_INST (4'b0001), pause after 2 bits
        step_expect_state(1'b1, 1'b0, S_SEL_DR, 1'b0, "PIR: RTI->SEL_DR");
        step_expect_state(1'b1, 1'b0, S_SEL_IR, 1'b0, "PIR: SEL_DR->SEL_IR");
        step_expect_state(1'b0, 1'b0, S_CAP_IR, 1'b0, "PIR: SEL_IR->CAP_IR");
        step_expect_state(1'b0, 1'b0, S_SHIFT_IR, 1'b0, "PIR: CAP_IR->SHIFT_IR");

        // Shift bits 0 and 1 of IR4_IDCODE, exiting to PAUSE_IR on bit 1
        jtag_tick(1'b0, IR4_IDCODE[0], tdo_s, en_s);
        check_cond(en_s===1'b1, "TDO_EN=1 on IR shift bit 0");
        cap_ir[0]=tdo_s;

        jtag_tick(1'b1, IR4_IDCODE[1], tdo_s, en_s);
        check_cond(en_s===1'b1, "TDO_EN=1 on IR shift bit 1");
        cap_ir[1]=tdo_s;
        check_cond(TAP_STATE_DEBUG===S_EXIT1_IR, "Entered EXIT1_IR for Pause-IR");

        step_expect_state(1'b0, 1'b0, S_PAUSE_IR, 1'b0, "EXIT1_IR->PAUSE_IR");
        // Hold in PAUSE_IR for 3 cycles: active IR must NOT change, TDO/TDO_EN must stay 0
        for (idx=0; idx<3; idx=idx+1) begin
            jtag_tick(1'b0, 1'b1, tdo_s, en_s);
            check_cond(TAP_STATE_DEBUG===S_PAUSE_IR, "Stay in PAUSE_IR");
            check_cond(en_s===1'b0&&tdo_s===1'b0, "TDO/TDO_EN remain 0 in PAUSE_IR");
            check_cond(ACTIVE_IR_DEBUG===IR4_UNSUPP, "Active IR unchanged before UPDATE_IR");
        end
        step_expect_state(1'b1, 1'b0, S_EXIT2_IR, 1'b0, "PAUSE_IR->EXIT2_IR");
        step_expect_state(1'b0, 1'b0, S_SHIFT_IR, 1'b0, "EXIT2_IR->SHIFT_IR (resume)");

        // Resume remaining bits 2 and 3
        jtag_tick(1'b0, IR4_IDCODE[2], tdo_s, en_s);
        check_cond(en_s===1'b1, "TDO_EN=1 on resumed IR bit 2");
        cap_ir[2]=tdo_s;

        jtag_tick(1'b1, IR4_IDCODE[3], tdo_s, en_s);
        check_cond(en_s===1'b1, "TDO_EN=1 on resumed IR bit 3");
        cap_ir[3]=tdo_s;
        check_cond(ACTIVE_IR_DEBUG===IR4_UNSUPP, "Active IR still unchanged in EXIT1_IR");

        step_expect_state(1'b1, 1'b0, S_UPDATE_IR, 1'b0, "EXIT1_IR->UPDATE_IR");
        check_cond(ACTIVE_IR_DEBUG===IR4_UNSUPP, "Active IR latches at posedge of UPDATE_IR");
        step_expect_state(1'b0, 1'b0, S_RTI, 1'b0, "UPDATE_IR->RTI");
        check_cond(cap_ir[1:0]===2'b01, "Resumed IR scan still captured 2'b01");
        check_cond(ACTIVE_IR_DEBUG===IR4_IDCODE, "Pause-IR/resume loaded IDCODE_INST");

        // Now perform 32-bit IDCODE readout with Pause-DR after 12 bits
        cap_id=32'h0000_0000;
        step_expect_state(1'b1, 1'b0, S_SEL_DR, 1'b0, "PDR: RTI->SEL_DR");
        step_expect_state(1'b0, 1'b0, S_CAP_DR, 1'b0, "PDR: SEL_DR->CAP_DR");
        step_expect_state(1'b0, 1'b0, S_SHIFT_DR, 1'b0, "PDR: CAP_DR->SHIFT_DR");

        for (idx=0; idx<12; idx=idx+1) begin
            jtag_tick((idx==11)?1'b1:1'b0, 1'b0, tdo_s, en_s);
            check_cond(en_s===1'b1, "TDO_EN=1 during IDCODE first 12 bits");
            cap_id[idx]=tdo_s;
        end
        step_expect_state(1'b0, 1'b0, S_PAUSE_DR, 1'b0, "EXIT1_DR->PAUSE_DR");
        for (idx=0; idx<4; idx=idx+1) begin
            jtag_tick(1'b0, 1'b1, tdo_s, en_s);
            check_cond(en_s===1'b0&&tdo_s===1'b0, "TDO/TDO_EN idle during PAUSE_DR");
        end
        step_expect_state(1'b1, 1'b0, S_EXIT2_DR, 1'b0, "PAUSE_DR->EXIT2_DR");
        step_expect_state(1'b0, 1'b0, S_SHIFT_DR, 1'b0, "EXIT2_DR->SHIFT_DR (resume)");

        for (idx=12; idx<32; idx=idx+1) begin
            jtag_tick((idx==31)?1'b1:1'b0, 1'b0, tdo_s, en_s);
            check_cond(en_s===1'b1, "TDO_EN=1 during IDCODE resumed 20 bits");
            cap_id[idx]=tdo_s;
        end
        step_expect_state(1'b1, 1'b0, S_UPDATE_DR, 1'b0, "EXIT1_DR->UPDATE_DR");
        step_expect_state(1'b0, 1'b0, S_RTI, 1'b0, "UPDATE_DR->RTI");
        check_cond(cap_id===DEF_IDCODE, "Pause-DR/resume IDCODE readout equals 32'h12345679");

        // ------------------------------------------------------------------
        // TEST 7: TMS 5-cycle reset from ALL 16 TAP states
        // ------------------------------------------------------------------
        $display("--- TEST 7: TMS 5-cycle reset from every TAP state ---");
        for (idx=0; idx<16; idx=idx+1) begin
            tms_reset();
            check_cond(TAP_STATE_DEBUG===S_TLR, "Pre-reset TLR ok");
            goto_state_from_tlr(idx[3:0]);
            check_cond(TAP_STATE_DEBUG===idx[3:0], "Reached target starting state");
            // Load BYPASS first so we also prove TMS reset restores IDCODE
            if (idx[3:0]==S_RTI) begin
                load_ir_4(IR4_BYPASS, cap_ir);
                check_cond(ACTIVE_IR_DEBUG===IR4_BYPASS, "Loaded BYPASS before TMS reset");
            end
            tms_reset();
            check_cond(TAP_STATE_DEBUG===S_TLR, "5x TMS=1 reaches TEST_LOGIC_RESET");
            check_cond(ACTIVE_IR_DEBUG===IR4_IDCODE, "TMS reset restores IDCODE instruction");
            check_cond(TDO_EN===1'b0&&TDO===1'b0, "TDO/TDO_EN cleared after TMS reset");
        end

        // ------------------------------------------------------------------
        // TEST 8: Mid-shift asynchronous TRST_N reset
        // ------------------------------------------------------------------
        $display("--- TEST 8: Asynchronous TRST_N reset from active SHIFT_DR ---");
        step_expect_state(1'b0, 1'b0, S_RTI, 1'b0, "TLR->RTI");
        load_ir_4(IR4_BYPASS, cap_ir);
        step_expect_state(1'b1, 1'b0, S_SEL_DR, 1'b0, "ASYNC: RTI->SEL_DR");
        step_expect_state(1'b0, 1'b0, S_CAP_DR, 1'b0, "ASYNC: SEL_DR->CAP_DR");
        step_expect_state(1'b0, 1'b0, S_SHIFT_DR, 1'b0, "ASYNC: CAP_DR->SHIFT_DR");
        // Wait for falling edge so TDO_EN becomes 1 while in SHIFT_DR
        @(negedge TCK);
        #2;
        check_cond(TDO_EN===1'b1, "TDO_EN is active inside SHIFT_DR before TRST_N");
        // Assert TRST_N asynchronously without waiting for any TCK edge
        TRST_N=1'b0;
        #2;
        check_cond(TAP_STATE_DEBUG===S_TLR, "Async TRST_N forces TEST_LOGIC_RESET immediately");
        check_cond(ACTIVE_IR_DEBUG===IR4_IDCODE, "Async TRST_N restores IDCODE_INST immediately");
        check_cond(TDO_EN===1'b0&&TDO===1'b0, "Async TRST_N clears TDO_EN/TDO immediately");
        @(negedge TCK);
        #1;
        TRST_N=1'b1;

        // ------------------------------------------------------------------
        // TEST 9: Parameterized 5-bit IR instance verification
        // ------------------------------------------------------------------
        $display("--- TEST 9: Parameterized 5-bit IR and custom IDCODE verification ---");
        check_cond(TAP_STATE_DEBUG_5===S_TLR, "IR5 instance starts in TLR");
        check_cond(ACTIVE_IR_DEBUG_5===IR5_IDCODE, "IR5 instance resets to custom IDCODE_INST");

        // TLR -> RTI -> IR scan (load BYPASS = 5'b11111)
        jtag_tick_5(0, 0, tdo_s, en_s); // RTI
        jtag_tick_5(1, 0, tdo_s, en_s); // SEL_DR
        jtag_tick_5(1, 0, tdo_s, en_s); // SEL_IR
        jtag_tick_5(0, 0, tdo_s, en_s); // CAP_IR
        jtag_tick_5(0, 0, tdo_s, en_s); // SHIFT_IR
        for (idx=0; idx<5; idx=idx+1) begin
            jtag_tick_5((idx==4)?1'b1:1'b0, IR5_BYPASS[idx], tdo_s, en_s);
            cap_ir5[idx]=tdo_s;
        end
        check_cond(cap_ir5[1:0]===2'b01, "IR5 Capture-IR LSBs equal 2'b01");
        jtag_tick_5(1, 0, tdo_s, en_s); // UPDATE_IR
        jtag_tick_5(0, 0, tdo_s, en_s); // RTI
        check_cond(ACTIVE_IR_DEBUG_5===IR5_BYPASS, "IR5 loaded 5-bit BYPASS");

        // Verify 1-bit BYPASS on IR5 instance
        jtag_tick_5(1, 0, tdo_s, en_s); // SEL_DR
        jtag_tick_5(0, 0, tdo_s, en_s); // CAP_DR
        jtag_tick_5(0, 0, tdo_s, en_s); // SHIFT_DR
        for (idx=0; idx<8; idx=idx+1) begin
            jtag_tick_5((idx==7)?1'b1:1'b0, (idx==0)?1'b1:((idx==3)?1'b1:1'b0), tdo_s, en_s);
            byp5_out[idx]=tdo_s;
        end
        jtag_tick_5(1, 0, tdo_s, en_s); // UPDATE_DR
        jtag_tick_5(0, 0, tdo_s, en_s); // RTI
        check_cond(byp5_out[0]===1'b0&&byp5_out[7:1]===7'b0001001,
                   "IR5 1-bit BYPASS shift verified");

        // Load custom IDCODE_INST (5'b01010) and read 32-bit ALT_IDCODE
        jtag_tick_5(1, 0, tdo_s, en_s); // SEL_DR
        jtag_tick_5(1, 0, tdo_s, en_s); // SEL_IR
        jtag_tick_5(0, 0, tdo_s, en_s); // CAP_IR
        jtag_tick_5(0, 0, tdo_s, en_s); // SHIFT_IR
        for (idx=0; idx<5; idx=idx+1) begin
            jtag_tick_5((idx==4)?1'b1:1'b0, IR5_IDCODE[idx], tdo_s, en_s);
        end
        jtag_tick_5(1, 0, tdo_s, en_s); // UPDATE_IR
        jtag_tick_5(0, 0, tdo_s, en_s); // RTI
        check_cond(ACTIVE_IR_DEBUG_5===IR5_IDCODE, "IR5 loaded custom IDCODE_INST 5'b01010");

        jtag_tick_5(1, 0, tdo_s, en_s); // SEL_DR
        jtag_tick_5(0, 0, tdo_s, en_s); // CAP_DR
        jtag_tick_5(0, 0, tdo_s, en_s); // SHIFT_DR
        for (idx=0; idx<32; idx=idx+1) begin
            jtag_tick_5((idx==31)?1'b1:1'b0, 1'b0, tdo_s, en_s);
            cap_id5[idx]=tdo_s;
        end
        jtag_tick_5(1, 0, tdo_s, en_s); // UPDATE_DR
        jtag_tick_5(0, 0, tdo_s, en_s); // RTI
        check_cond(cap_id5===ALT_IDCODE, "IR5 custom IDCODE readout equals 32'hCAFEBAB1");

        // ------------------------------------------------------------------
        // Final Summary
        // ------------------------------------------------------------------
        $display("============================================================");
        $display("TB1 SUMMARY (tb_jtag_tap_controller)");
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
