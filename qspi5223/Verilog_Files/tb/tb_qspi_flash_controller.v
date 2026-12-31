`timescale 1ns/1ps

// Self-Checking Testbench for QSPI Flash Controller & Behavioral W25Q64JV Model
// Covers all 12 mandatory test scenarios, bus-level protocol checking,
// per-lane tri-state connectivity without contention, and VCD waveform generation.
module tb_qspi_flash_controller;

    // -------------------------------------------------------------------------
    // Parameters
    // -------------------------------------------------------------------------
    parameter integer CLK_PERIOD_NS=10; // 100 MHz system clock
    parameter[15:0] CTRL_CLK_DIV=16'd2;
    parameter[7:0] MAX_XFER_LEN=8'd16;
    parameter[0:0] FLASH_DEFAULT_QE=1'b1;
    localparam integer TX_TIMEOUT_CYC=10000;

    localparam[2:0]
        OP_WRITE_ENABLE=3'b000,
        OP_READ_STATUS=3'b001,
        OP_NORMAL_READ=3'b010,
        OP_QUAD_READ=3'b011,
        OP_PAGE_PROGRAM=3'b100,
        OP_QUAD_PAGE_PROGRAM=3'b101,
        OP_SECTOR_ERASE=3'b110,
        OP_INVALID=3'b111;

    // -------------------------------------------------------------------------
    // Host-side & bus signals
    // -------------------------------------------------------------------------
    reg clk;
    reg rst_n;
    reg start;
    reg[2:0] operation;
    reg[23:0] address;
    reg[7:0] transfer_len;

    reg[7:0] tx_data;
    reg tx_valid;
    wire tx_ready;

    wire[7:0] rx_data;
    wire rx_valid;
    reg rx_ready;

    wire busy;
    wire done;
    wire error;

    wire flash_cs_n;
    wire flash_sclk;

    // Separate bidirectional control wires from controller & flash model
    wire[3:0] ctrl_io_out;
    wire[3:0] ctrl_io_oe;
    wire[3:0] flash_io_out;
    wire[3:0] flash_io_oe;

    // Shared 4-bit bidirectional QSPI bus
    wire[3:0] qspi_io;

    // Individual tri-state assignments for each of the four IO lines
    // Controller drivers
    assign qspi_io[0]=ctrl_io_oe[0]?ctrl_io_out[0]: 1'bz;
    assign qspi_io[1]=ctrl_io_oe[1]?ctrl_io_out[1]: 1'bz;
    assign qspi_io[2]=ctrl_io_oe[2]?ctrl_io_out[2]: 1'bz;
    assign qspi_io[3]=ctrl_io_oe[3]?ctrl_io_out[3]: 1'bz;

    // Flash model drivers
    assign qspi_io[0]=flash_io_oe[0]?flash_io_out[0]: 1'bz;
    assign qspi_io[1]=flash_io_oe[1]?flash_io_out[1]: 1'bz;
    assign qspi_io[2]=flash_io_oe[2]?flash_io_out[2]: 1'bz;
    assign qspi_io[3]=flash_io_oe[3]?flash_io_out[3]: 1'bz;

    // -------------------------------------------------------------------------
    // DUT Instantiation: Synthesizable QSPI Master Controller
    // -------------------------------------------------------------------------
    qspi_flash_controller #(
        .CLK_DIV(CTRL_CLK_DIV),
        .MAX_TRANSFER_LEN(MAX_XFER_LEN)
    ) dut(
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .operation(operation),
        .address(address),
        .transfer_len(transfer_len),
        .tx_data(tx_data),
        .tx_valid(tx_valid),
        .tx_ready(tx_ready),
        .rx_data(rx_data),
        .rx_valid(rx_valid),
        .rx_ready(rx_ready),
        .busy(busy),
        .done(done),
        .error(error),
        .flash_cs_n(flash_cs_n),
        .flash_sclk(flash_sclk),
        .flash_io_out(ctrl_io_out),
        .flash_io_oe(ctrl_io_oe),
        .flash_io_in(qspi_io)
    );

    // -------------------------------------------------------------------------
    // Behavioral Flash Memory Model Instantiation
    // -------------------------------------------------------------------------
    qspi_flash_model #(
        .MEM_SIZE(16384),
        .ADDR_BITS(14),
        .PAGE_SIZE(256),
        .SECTOR_SIZE(4096),
        .DEFAULT_QE(FLASH_DEFAULT_QE),
        .PROG_BUSY_CYCLES(150),
        .ERASE_BUSY_CYCLES(300),
        .INT_OSC_HALF_NS(5)
    ) u_flash(
        .cs_n(flash_cs_n),
        .sclk(flash_sclk),
        .io_in(qspi_io),
        .io_out(flash_io_out),
        .io_oe(flash_io_oe)
    );

    // -------------------------------------------------------------------------
    // Clock Generator & Global Watchdog Timeout
    // -------------------------------------------------------------------------
    initial begin
        clk=1'b0;
        forever #(CLK_PERIOD_NS/2) clk=~clk;
    end

    initial begin
        $dumpfile("waveforms/qspi_flash_controller_tb.vcd");
        $dumpvars(0, tb_qspi_flash_controller);
    end

    initial begin
        #1000000;
        $display("FATAL [%0t]: Global simulation timeout exceeded!", $time);
        $finish;
    end

    // -------------------------------------------------------------------------
    // Continuous Bus Contention & Protocol Monitor
    // -------------------------------------------------------------------------
    integer contention_errors;
    integer mon_sclk_cnt;
    integer mon_dummy_cnt;
    integer mon_dir_errors;
    reg[7:0] mon_cmd;
    reg[23:0] mon_addr;
    reg[7:0] mon_quad_data[0:31];
    reg[7:0] mon_nibble_hi;
    integer mon_quad_bytes;
    integer mon_nibble_phase;

    always@(posedge clk) begin
        if (rst_n) begin
            if ((ctrl_io_oe&flash_io_oe)!==4'b0000) begin
                $display("ERROR [%0t]: Bus contention detected! ctrl_oe=%b flash_oe=%b",
                         $time, ctrl_io_oe, flash_io_oe);
                contention_errors=contention_errors+1;
            end
        end
    end

    always@(negedge flash_cs_n) begin
        mon_sclk_cnt=0;
        mon_dummy_cnt=0;
        mon_dir_errors=0;
        mon_cmd=8'h00;
        mon_addr=24'h000000;
        mon_quad_bytes=0;
        mon_nibble_phase=0;
        mon_nibble_hi=8'h00;
    end

    always@(posedge flash_sclk) begin
        if (!flash_cs_n) begin
            mon_sclk_cnt=mon_sclk_cnt+1;

            if (mon_sclk_cnt<=8) begin
                if ((ctrl_io_oe!==4'b0001)||(flash_io_oe!==4'b0000)) begin
                    mon_dir_errors=mon_dir_errors+1;
                end
                mon_cmd={mon_cmd[6:0], qspi_io[0]};
            end else if ((mon_cmd==8'h03)||(mon_cmd==8'h6B)||
                         (mon_cmd==8'h02)||(mon_cmd==8'h32)||
                         (mon_cmd==8'h20)) begin
                if (mon_sclk_cnt<=32) begin
                    if ((ctrl_io_oe!==4'b0001)||(flash_io_oe!==4'b0000)) begin
                        mon_dir_errors=mon_dir_errors+1;
                    end
                    mon_addr={mon_addr[22:0], qspi_io[0]};
                end else if (mon_cmd==8'h6B) begin
                    if (mon_sclk_cnt<=40) begin
                        // 8 dummy clock cycles: both controller and flash release bus
                        if ((ctrl_io_oe!==4'b0000)||(flash_io_oe!==4'b0000)||
                            (qspi_io!==4'bzzzz)) begin
                            mon_dir_errors=mon_dir_errors+1;
                        end
                        mon_dummy_cnt=mon_dummy_cnt+1;
                    end else begin
                        if ((ctrl_io_oe!==4'b0000)||(flash_io_oe!==4'b1111)) begin
                            mon_dir_errors=mon_dir_errors+1;
                        end
                        if (mon_nibble_phase==0) begin
                            mon_nibble_hi[7:4]=qspi_io;
                            mon_nibble_phase=1;
                        end else begin
                            if (mon_quad_bytes<32) begin
                                mon_quad_data[mon_quad_bytes]={mon_nibble_hi[7:4], qspi_io};
                                mon_quad_bytes=mon_quad_bytes+1;
                            end
                            mon_nibble_phase=0;
                        end
                    end
                end else if (mon_cmd==8'h32) begin
                    if ((ctrl_io_oe!==4'b1111)||(flash_io_oe!==4'b0000)) begin
                        mon_dir_errors=mon_dir_errors+1;
                    end
                    if (mon_nibble_phase==0) begin
                        mon_nibble_hi[7:4]=qspi_io;
                        mon_nibble_phase=1;
                    end else begin
                        if (mon_quad_bytes<32) begin
                            mon_quad_data[mon_quad_bytes]={mon_nibble_hi[7:4], qspi_io};
                            mon_quad_bytes=mon_quad_bytes+1;
                        end
                        mon_nibble_phase=0;
                    end
                end else if (mon_cmd==8'h02) begin
                    if ((ctrl_io_oe!==4'b0001)||(flash_io_oe!==4'b0000)) begin
                        mon_dir_errors=mon_dir_errors+1;
                    end
                end else if (mon_cmd==8'h03) begin
                    if ((ctrl_io_oe!==4'b0000)||(flash_io_oe!==4'b0010)) begin
                        mon_dir_errors=mon_dir_errors+1;
                    end
                end
            end else if (mon_cmd==8'h05) begin
                if ((ctrl_io_oe!==4'b0000)||(flash_io_oe!==4'b0010)) begin
                    mon_dir_errors=mon_dir_errors+1;
                end
            end
        end
    end

    // -------------------------------------------------------------------------
    // Testbench Data Buffers & Scoreboard Counters
    // -------------------------------------------------------------------------
    reg[7:0] tx_buf[0:31];
    reg[7:0] rx_buf[0:31];
    reg[7:0] exp_buf[0:31];

    integer total_tests;
    integer passed_tests;
    integer failed_tests;
    integer cur_test_errors;
    integer i;

    // -------------------------------------------------------------------------
    // Helper Tasks: Reset, Transaction Execution, Status Polling, Assertions
    // -------------------------------------------------------------------------
    task apply_reset;
        begin
            rst_n=1'b0;
            start=1'b0;
            operation=3'b000;
            address=24'd0;
            transfer_len=8'd0;
            tx_data=8'd0;
            tx_valid=1'b0;
            rx_ready=1'b0;
            repeat (5)@(posedge clk);
            @(negedge clk);
            rst_n=1'b1;
            repeat (2)@(posedge clk);
        end
    endtask

    task check_bus_idle;
        input[255:0] ctx;
        begin
            if (flash_cs_n!==1'b1) begin
                $display("  FAIL [%0s]: flash_cs_n expected 1, got %b", ctx, flash_cs_n);
                cur_test_errors=cur_test_errors+1;
            end
            if (flash_sclk!==1'b0) begin
                $display("  FAIL [%0s]: flash_sclk expected 0, got %b", ctx, flash_sclk);
                cur_test_errors=cur_test_errors+1;
            end
            if (ctrl_io_oe!==4'b0000) begin
                $display("  FAIL [%0s]: ctrl_io_oe expected 0000, got %b", ctx, ctrl_io_oe);
                cur_test_errors=cur_test_errors+1;
            end
            if (flash_io_oe!==4'b0000) begin
                $display("  FAIL [%0s]: flash_io_oe expected 0000, got %b", ctx, flash_io_oe);
                cur_test_errors=cur_test_errors+1;
            end
            if (qspi_io!==4'bzzzz) begin
                $display("  FAIL [%0s]: qspi_io expected zzzz when released, got %b", ctx, qspi_io);
                cur_test_errors=cur_test_errors+1;
            end
        end
    endtask

    task exec_transaction;
        input[2:0] op;
        input[23:0] addr;
        input[7:0] len;
        input integer tx_stall_cyc;
        input integer rx_throttle_mode;
        output got_done;
        output got_error;
        integer cyc;
        integer tx_idx;
        integer rx_idx;
        integer stall_cnt;
        integer rx_tog;
        reg is_write_op;
        reg tx_accepted;
        begin
            got_done=1'b0;
            got_error=1'b0;
            tx_idx=0;
            rx_idx=0;
            stall_cnt=0;
            rx_tog=0;
            tx_accepted=1'b0;
            is_write_op=(op==OP_PAGE_PROGRAM)||(op==OP_QUAD_PAGE_PROGRAM);

            @(negedge clk);
            operation=op;
            address=addr;
            transfer_len=len;
            start=1'b1;
            tx_valid=1'b0;
            rx_ready=1'b0;

            @(posedge clk);
            @(negedge clk);
            start=1'b0;

            cyc=0;
            while (!got_done&&!got_error&&(cyc<TX_TIMEOUT_CYC)) begin
                if (tx_accepted) begin
                    tx_valid=1'b0;
                    tx_accepted=1'b0;
                end

                // Drive TX stream on negedge before next posedge
                if (is_write_op&&(tx_idx<len)) begin
                    if (!tx_valid) begin
                        if (tx_stall_cyc==0) begin
                            tx_data=tx_buf[tx_idx];
                            tx_valid=1'b1;
                        end else if (tx_ready) begin
                            if (stall_cnt<tx_stall_cyc) begin
                                stall_cnt=stall_cnt+1;
                                tx_valid=1'b0;
                            end else begin
                                tx_data=tx_buf[tx_idx];
                                tx_valid=1'b1;
                                stall_cnt=0;
                            end
                        end
                    end
                end else begin
                    tx_valid=1'b0;
                end

                // Drive RX ready on negedge (supports continuous ready or throttled ready)
                if (rx_throttle_mode==0) begin
                    rx_ready=1'b1;
                end else begin
                    rx_tog=rx_tog+1;
                    rx_ready=(rx_tog%2==0)?1'b1: 1'b0;
                end

                @(posedge clk);
                cyc=cyc+1;

                if (tx_valid&&tx_ready) begin
                    tx_idx=tx_idx+1;
                    tx_accepted=1'b1;
                end

                if (rx_valid&&rx_ready) begin
                    if (rx_idx<32) begin
                        rx_buf[rx_idx]=rx_data;
                    end
                    rx_idx=rx_idx+1;
                end

                if (done) begin
                    got_done=1'b1;
                end
                if (error) begin
                    got_error=1'b1;
                end

                @(negedge clk);
            end

            tx_valid=1'b0;
            rx_ready=1'b0;

            if (cyc>=TX_TIMEOUT_CYC) begin
                $display("  FAIL: Transaction timeout (op=%b addr=%h len=%0d)", op, addr, len);
                cur_test_errors=cur_test_errors+1;
            end

            // Verify single-cycle done/error pulse deasserts cleanly on next cycle
            @(posedge clk);
            @(negedge clk);
            if (done!==1'b0||error!==1'b0||busy!==1'b0) begin
                $display("  FAIL: Post-completion pulse/busy check failed (done=%b err=%b busy=%b)",
                         done, error, busy);
                cur_test_errors=cur_test_errors+1;
            end
        end
    endtask

    task read_status_reg1;
        output[7:0] status_val;
        reg d_ok;
        reg e_ok;
        begin
            exec_transaction(OP_READ_STATUS, 24'd0, 8'd1, 0, 0, d_ok, e_ok);
            if (!d_ok||e_ok) begin
                $display("  FAIL: READ_STATUS failed (done=%b err=%b)", d_ok, e_ok);
                cur_test_errors=cur_test_errors+1;
            end
            status_val=rx_buf[0];
        end
    endtask

    task wait_flash_ready;
        output integer polls;
        reg[7:0] sr1;
        begin
            polls=0;
            sr1=8'h01;
            while (sr1[0]&&(polls<100)) begin
                read_status_reg1(sr1);
                polls=polls+1;
            end
            if (sr1[0]) begin
                $display("  FAIL: Flash WIP remained stuck at 1 after %0d polls", polls);
                cur_test_errors=cur_test_errors+1;
            end
        end
    endtask

    task do_wren;
        reg d_ok;
        reg e_ok;
        begin
            exec_transaction(OP_WRITE_ENABLE, 24'd0, 8'd0, 0, 0, d_ok, e_ok);
            if (!d_ok||e_ok) begin
                $display("  FAIL: WRITE_ENABLE failed (done=%b err=%b)", d_ok, e_ok);
                cur_test_errors=cur_test_errors+1;
            end
        end
    endtask

    task begin_test;
        input integer tnum;
        input[511:0] tname;
        begin
            total_tests=total_tests+1;
            cur_test_errors=0;
            $display("----------------------------------------------------------------");
            $display("TEST %0d: %0s", tnum, tname);
        end
    endtask

    task end_test;
        input integer tnum;
        begin
            if ((cur_test_errors==0)&&(contention_errors==0)) begin
                passed_tests=passed_tests+1;
                $display("  -> PASS (Test %0d)", tnum);
            end else begin
                failed_tests=failed_tests+1;
                $display("  -> FAIL (Test %0d: %0d error(s), contention=%0d)",
                         tnum, cur_test_errors, contention_errors);
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // Main Verification Sequence (Tests 1 through 12)
    // -------------------------------------------------------------------------
    reg d_flag;
    reg e_flag;
    reg[7:0] sr1_val;
    integer poll_cnt;

    initial begin
        total_tests=0;
        passed_tests=0;
        failed_tests=0;
        cur_test_errors=0;
        contention_errors=0;

        $display("================================================================");
        $display("      QSPI FLASH CONTROLLER SELF-CHECKING VERIFICATION SUITE    ");
        $display("================================================================");

        // ---------------------------------------------------------------------
        // TEST 1: Reset
        // ---------------------------------------------------------------------
        begin_test(1, "Reset and Idle State Verification");
        apply_reset();
        if (busy!==1'b0||done!==1'b0||error!==1'b0||
            rx_valid!==1'b0||tx_ready!==1'b0) begin
            $display("  FAIL: Host idle outputs invalid after reset");
            cur_test_errors=cur_test_errors+1;
        end
        check_bus_idle("Test1_Reset");
        end_test(1);

        // ---------------------------------------------------------------------
        // TEST 2: Write Enable (06h)
        // ---------------------------------------------------------------------
        begin_test(2, "Write Enable (06h)");
        do_wren();
        if (mon_cmd!==8'h06||mon_sclk_cnt!==8||mon_dir_errors!==0) begin
            $display("  FAIL: WREN protocol mismatch (cmd=%h sclk=%0d dir_err=%0d)",
                     mon_cmd, mon_sclk_cnt, mon_dir_errors);
            cur_test_errors=cur_test_errors+1;
        end
        check_bus_idle("Test2_WREN");
        if (u_flash.wel!==1'b1) begin
            $display("  FAIL: Flash WEL expected 1, got %b", u_flash.wel);
            cur_test_errors=cur_test_errors+1;
        end
        read_status_reg1(sr1_val);
        if (sr1_val!==8'h02) begin
            $display("  FAIL: SR1 after WREN expected 8'h02, got 8'h%02h", sr1_val);
            cur_test_errors=cur_test_errors+1;
        end
        end_test(2);

        // ---------------------------------------------------------------------
        // TEST 3: Normal Page Program (02h)
        // ---------------------------------------------------------------------
        begin_test(3, "Normal Page Program (02h)");
        tx_buf[0]=8'hA5;
        tx_buf[1]=8'h5A;
        tx_buf[2]=8'h3C;
        tx_buf[3]=8'hC3;
        exec_transaction(OP_PAGE_PROGRAM, 24'h000120, 8'd4, 0, 0, d_flag, e_flag);
        if (!d_flag||e_flag) begin
            $display("  FAIL: Page Program completion error");
            cur_test_errors=cur_test_errors+1;
        end
        if (mon_cmd!==8'h02||mon_addr!==24'h000120||
            mon_sclk_cnt!==64||mon_dir_errors!==0) begin
            $display("  FAIL: PP protocol mismatch (cmd=%h addr=%h sclk=%0d dir_err=%0d)",
                     mon_cmd, mon_addr, mon_sclk_cnt, mon_dir_errors);
            cur_test_errors=cur_test_errors+1;
        end
        check_bus_idle("Test3_PP");
        wait_flash_ready(poll_cnt);
        for (i=0;i<4;i=i+1) begin
            if (u_flash.mem[14'h0120+i]!==tx_buf[i]) begin
                $display("  FAIL: Flash mem[0x%04h] expected 8'h%02h, got 8'h%02h",
                         14'h0120+i, tx_buf[i], u_flash.mem[14'h0120+i]);
                cur_test_errors=cur_test_errors+1;
            end
        end
        end_test(3);

        // ---------------------------------------------------------------------
        // TEST 4: Normal Read (03h)
        // ---------------------------------------------------------------------
        begin_test(4, "Normal Read (03h)");
        exec_transaction(OP_NORMAL_READ, 24'h000120, 8'd4, 0, 0, d_flag, e_flag);
        if (!d_flag||e_flag) begin
            $display("  FAIL: Normal Read completion error");
            cur_test_errors=cur_test_errors+1;
        end
        if (mon_cmd!==8'h03||mon_addr!==24'h000120||
            mon_sclk_cnt!==64||mon_dir_errors!==0) begin
            $display("  FAIL: Read protocol mismatch (cmd=%h addr=%h sclk=%0d dir_err=%0d)",
                     mon_cmd, mon_addr, mon_sclk_cnt, mon_dir_errors);
            cur_test_errors=cur_test_errors+1;
        end
        check_bus_idle("Test4_Read");
        for (i=0;i<4;i=i+1) begin
            if (rx_buf[i]!==tx_buf[i]) begin
                $display("  FAIL: Read byte %0d expected 8'h%02h, got 8'h%02h",
                         i, tx_buf[i], rx_buf[i]);
                cur_test_errors=cur_test_errors+1;
            end
        end
        end_test(4);

        // ---------------------------------------------------------------------
        // TEST 5: Status Register (05h) - WEL and WIP Behavior
        // ---------------------------------------------------------------------
        begin_test(5, "Status Register (05h) WEL & WIP Behavior");
        do_wren();
        read_status_reg1(sr1_val);
        if (sr1_val!==8'h02) begin
            $display("  FAIL: Expected SR1=8'h02 (WEL=1,WIP=0), got 8'h%02h", sr1_val);
            cur_test_errors=cur_test_errors+1;
        end

        tx_buf[0]=8'hDE;
        tx_buf[1]=8'hAD;
        exec_transaction(OP_PAGE_PROGRAM, 24'h000200, 8'd2, 0, 0, d_flag, e_flag);
        if (!d_flag||e_flag) begin
            $display("  FAIL: Program start in Test 5 failed");
            cur_test_errors=cur_test_errors+1;
        end

        // Immediately poll status register while flash is internally programming (WIP=1)
        read_status_reg1(sr1_val);
        if (sr1_val[0]!==1'b1) begin
            $display("  FAIL: Expected WIP=1 immediately after Page Program, got SR1=8'h%02h", sr1_val);
            cur_test_errors=cur_test_errors+1;
        end

        // Wait until WIP clears and verify WEL also clears
        wait_flash_ready(poll_cnt);
        read_status_reg1(sr1_val);
        if (sr1_val!==8'h00) begin
            $display("  FAIL: Expected SR1=8'h00 (WEL=0,WIP=0) after completion, got 8'h%02h", sr1_val);
            cur_test_errors=cur_test_errors+1;
        end
        check_bus_idle("Test5_Status");
        end_test(5);

        // ---------------------------------------------------------------------
        // TEST 6: Quad Page Program (32h)
        // ---------------------------------------------------------------------
        begin_test(6, "Quad Input Page Program (32h)");
        do_wren();
        tx_buf[0]=8'h12;tx_buf[1]=8'h34;tx_buf[2]=8'h56;tx_buf[3]=8'h78;
        tx_buf[4]=8'h9A;tx_buf[5]=8'hBC;tx_buf[6]=8'hDE;tx_buf[7]=8'hF0;
        exec_transaction(OP_QUAD_PAGE_PROGRAM, 24'h000400, 8'd8, 0, 0, d_flag, e_flag);
        if (!d_flag||e_flag) begin
            $display("  FAIL: Quad Page Program failed");
            cur_test_errors=cur_test_errors+1;
        end
        // 8 cmd + 24 addr + (8 * 2) quad data = 48 SCLK edges
        if (mon_cmd!==8'h32||mon_addr!==24'h000400||
            mon_sclk_cnt!==48||mon_quad_bytes!==8||mon_dir_errors!==0) begin
            $display("  FAIL: Quad PP protocol mismatch (cmd=%h addr=%h sclk=%0d qbytes=%0d dir_err=%0d)",
                     mon_cmd, mon_addr, mon_sclk_cnt, mon_quad_bytes, mon_dir_errors);
            cur_test_errors=cur_test_errors+1;
        end
        for (i=0;i<8;i=i+1) begin
            if (mon_quad_data[i]!==tx_buf[i]) begin
                $display("  FAIL: Quad TX bus byte %0d expected 8'h%02h, got 8'h%02h",
                         i, tx_buf[i], mon_quad_data[i]);
                cur_test_errors=cur_test_errors+1;
            end
        end
        check_bus_idle("Test6_QuadPP");
        wait_flash_ready(poll_cnt);
        for (i=0;i<8;i=i+1) begin
            if (u_flash.mem[14'h0400+i]!==tx_buf[i]) begin
                $display("  FAIL: Flash mem[0x%04h] expected 8'h%02h, got 8'h%02h",
                         14'h0400+i, tx_buf[i], u_flash.mem[14'h0400+i]);
                cur_test_errors=cur_test_errors+1;
            end
        end
        end_test(6);

        // ---------------------------------------------------------------------
        // TEST 7: Quad Output Fast Read (6Bh) with 8 Dummy Cycles
        // ---------------------------------------------------------------------
        begin_test(7, "Quad Output Fast Read (6Bh) & 8 Dummy Cycles");
        exec_transaction(OP_QUAD_READ, 24'h000400, 8'd8, 0, 0, d_flag, e_flag);
        if (!d_flag||e_flag) begin
            $display("  FAIL: Quad Read failed");
            cur_test_errors=cur_test_errors+1;
        end
        // 8 cmd + 24 addr + 8 dummy + (8 * 2) quad data = 56 SCLK edges
        if (mon_cmd!==8'h6B||mon_addr!==24'h000400||
            mon_dummy_cnt!==8||mon_sclk_cnt!==56||
            mon_quad_bytes!==8||mon_dir_errors!==0) begin
            $display("  FAIL: Quad Read protocol mismatch (cmd=%h addr=%h dummy=%0d sclk=%0d qbytes=%0d dir_err=%0d)",
                     mon_cmd, mon_addr, mon_dummy_cnt, mon_sclk_cnt, mon_quad_bytes, mon_dir_errors);
            cur_test_errors=cur_test_errors+1;
        end
        check_bus_idle("Test7_QuadRead");
        for (i=0;i<8;i=i+1) begin
            if (rx_buf[i]!==tx_buf[i]) begin
                $display("  FAIL: Quad RX byte %0d expected 8'h%02h, got 8'h%02h",
                         i, tx_buf[i], rx_buf[i]);
                cur_test_errors=cur_test_errors+1;
            end
        end
        end_test(7);

        // ---------------------------------------------------------------------
        // TEST 8: Program Without Write Enable
        // ---------------------------------------------------------------------
        begin_test(8, "Program Attempt Without Write Enable");
        read_status_reg1(sr1_val);
        if (sr1_val[1]!==1'b0) begin
            $display("  FAIL: Precondition WEL should be 0, got %b", sr1_val[1]);
            cur_test_errors=cur_test_errors+1;
        end
        tx_buf[0]=8'h11;tx_buf[1]=8'h22;tx_buf[2]=8'h33;tx_buf[3]=8'h44;
        exec_transaction(OP_PAGE_PROGRAM, 24'h000500, 8'd4, 0, 0, d_flag, e_flag);
        if (!d_flag||e_flag) begin
            $display("  FAIL: Controller should complete bus frame normally");
            cur_test_errors=cur_test_errors+1;
        end
        // Wait longer than PROG_BUSY_CYCLES to confirm no internal write occurred
        #2000;
        if (u_flash.wip!==1'b0) begin
            $display("  FAIL: Flash WIP asserted without WEL");
            cur_test_errors=cur_test_errors+1;
        end
        for (i=0;i<4;i=i+1) begin
            if (u_flash.mem[14'h0500+i]!==8'hFF) begin
                $display("  FAIL: Memory modified without WREN at 0x%04h: 8'h%02h",
                         14'h0500+i, u_flash.mem[14'h0500+i]);
                cur_test_errors=cur_test_errors+1;
            end
        end
        exec_transaction(OP_NORMAL_READ, 24'h000500, 8'd4, 0, 0, d_flag, e_flag);
        for (i=0;i<4;i=i+1) begin
            if (rx_buf[i]!==8'hFF) begin
                $display("  FAIL: Read back modified value without WREN: 8'h%02h", rx_buf[i]);
                cur_test_errors=cur_test_errors+1;
            end
        end
        check_bus_idle("Test8_NoWREN");
        end_test(8);

        // ---------------------------------------------------------------------
        // TEST 9: Sector Erase (20h)
        // ---------------------------------------------------------------------
        begin_test(9, "Sector Erase (20h) & Sector Isolation");
        // Program marker bytes in Sector 1 (0x001000) to confirm only Sector 0 erases
        do_wren();
        tx_buf[0]=8'hAA;
        tx_buf[1]=8'h55;
        exec_transaction(OP_PAGE_PROGRAM, 24'h001000, 8'd2, 0, 0, d_flag, e_flag);
        wait_flash_ready(poll_cnt);

        // Erase Sector 0 (0x000000 - 0x000FFF)
        do_wren();
        exec_transaction(OP_SECTOR_ERASE, 24'h000120, 8'd0, 0, 0, d_flag, e_flag);
        if (!d_flag||e_flag) begin
            $display("  FAIL: Sector Erase command failed");
            cur_test_errors=cur_test_errors+1;
        end
        if (mon_cmd!==8'h20||mon_addr!==24'h000120||
            mon_sclk_cnt!==32||mon_dir_errors!==0) begin
            $display("  FAIL: Sector Erase protocol mismatch (cmd=%h addr=%h sclk=%0d dir_err=%0d)",
                     mon_cmd, mon_addr, mon_sclk_cnt, mon_dir_errors);
            cur_test_errors=cur_test_errors+1;
        end

        // Confirm WIP=1 right after Sector Erase, then wait for completion
        read_status_reg1(sr1_val);
        if (sr1_val[0]!==1'b1) begin
            $display("  FAIL: Expected WIP=1 during Sector Erase, got SR1=8'h%02h", sr1_val);
            cur_test_errors=cur_test_errors+1;
        end
        wait_flash_ready(poll_cnt);

        // Check all 4096 bytes of Sector 0 are 8'hFF
        for (i=0;i<4096;i=i+1) begin
            if (u_flash.mem[i]!==8'hFF) begin
                $display("  FAIL: Sector 0 byte 0x%04h not erased (8'h%02h)", i, u_flash.mem[i]);
                cur_test_errors=cur_test_errors+1;
            end
        end
        // Check Sector 1 marker bytes remain untouched
        if ((u_flash.mem[14'h1000]!==8'hAA)||(u_flash.mem[14'h1001]!==8'h55)) begin
            $display("  FAIL: Sector 1 corrupted by Sector 0 erase!");
            cur_test_errors=cur_test_errors+1;
        end
        check_bus_idle("Test9_Erase");
        end_test(9);

        // ---------------------------------------------------------------------
        // TEST 10: Read After Erase
        // ---------------------------------------------------------------------
        begin_test(10, "Read After Erase (Normal & Quad Read)");
        exec_transaction(OP_NORMAL_READ, 24'h000120, 8'd4, 0, 0, d_flag, e_flag);
        if (!d_flag||e_flag) begin
            $display("  FAIL: Normal Read after erase failed");
            cur_test_errors=cur_test_errors+1;
        end
        for (i=0;i<4;i=i+1) begin
            if (rx_buf[i]!==8'hFF) begin
                $display("  FAIL: Normal Read erased byte %0d expected 8'hFF, got 8'h%02h",
                         i, rx_buf[i]);
                cur_test_errors=cur_test_errors+1;
            end
        end

        exec_transaction(OP_QUAD_READ, 24'h000400, 8'd8, 0, 0, d_flag, e_flag);
        if (!d_flag||e_flag) begin
            $display("  FAIL: Quad Read after erase failed");
            cur_test_errors=cur_test_errors+1;
        end
        for (i=0;i<8;i=i+1) begin
            if (rx_buf[i]!==8'hFF) begin
                $display("  FAIL: Quad Read erased byte %0d expected 8'hFF, got 8'h%02h",
                         i, rx_buf[i]);
                cur_test_errors=cur_test_errors+1;
            end
        end
        check_bus_idle("Test10_ReadAfterErase");
        end_test(10);

        // ---------------------------------------------------------------------
        // TEST 11: Invalid Transactions
        // ---------------------------------------------------------------------
        begin_test(11, "Invalid Transactions & Error Handling");
        // 11a: Invalid operation code (3'b111)
        exec_transaction(OP_INVALID, 24'h000000, 8'd1, 0, 0, d_flag, e_flag);
        if (!e_flag||d_flag) begin
            $display("  FAIL: Invalid operation did not assert error pulse");
            cur_test_errors=cur_test_errors+1;
        end
        check_bus_idle("Test11a_InvalidOp");

        // 11b: Zero transfer length on read & write commands
        exec_transaction(OP_NORMAL_READ, 24'h000000, 8'd0, 0, 0, d_flag, e_flag);
        if (!e_flag||d_flag) begin
            $display("  FAIL: Zero-length NORMAL_READ did not assert error");
            cur_test_errors=cur_test_errors+1;
        end
        exec_transaction(OP_QUAD_PAGE_PROGRAM, 24'h000000, 8'd0, 0, 0, d_flag, e_flag);
        if (!e_flag||d_flag) begin
            $display("  FAIL: Zero-length QUAD_PAGE_PROGRAM did not assert error");
            cur_test_errors=cur_test_errors+1;
        end
        exec_transaction(OP_READ_STATUS, 24'h000000, 8'd0, 0, 0, d_flag, e_flag);
        if (!e_flag||d_flag) begin
            $display("  FAIL: Zero-length READ_STATUS did not assert error");
            cur_test_errors=cur_test_errors+1;
        end

        // 11c: Length exceeding MAX_TRANSFER_LEN (17 > 16)
        exec_transaction(OP_QUAD_READ, 24'h000000, 8'd17, 0, 0, d_flag, e_flag);
        if (!e_flag||d_flag) begin
            $display("  FAIL: Over-max length (17) did not assert error");
            cur_test_errors=cur_test_errors+1;
        end

        // 11d: Page boundary crossing (0x0002FC + 8 bytes crosses 0x000300)
        do_wren();
        tx_buf[0]=8'h55;
        exec_transaction(OP_PAGE_PROGRAM, 24'h0002FC, 8'd8, 0, 0, d_flag, e_flag);
        if (!e_flag||d_flag) begin
            $display("  FAIL: Page-boundary crossing PP did not assert error");
            cur_test_errors=cur_test_errors+1;
        end
        exec_transaction(OP_QUAD_PAGE_PROGRAM, 24'h0002FC, 8'd8, 0, 0, d_flag, e_flag);
        if (!e_flag||d_flag) begin
            $display("  FAIL: Page-boundary crossing Quad PP did not assert error");
            cur_test_errors=cur_test_errors+1;
        end
        if (u_flash.mem[14'h02FC]!==8'hFF) begin
            $display("  FAIL: Rejected boundary-crossing write modified memory!");
            cur_test_errors=cur_test_errors+1;
        end
        check_bus_idle("Test11_Invalid");
        end_test(11);

        // ---------------------------------------------------------------------
        // TEST 12: Multiple Consecutive Transactions (16B Max, Backpressure, NOR 1->0)
        // ---------------------------------------------------------------------
        begin_test(12, "Multiple Consecutive Transactions & Handshake Backpressure");
        // 12a: Maximum 16-byte Quad Page Program up to exact page end (0x0020F0 + 16 = 0x002100)
        do_wren();
        for (i=0;i<16;i=i+1) begin
            tx_buf[i]=8'hA0+i[7:0];
            exp_buf[i]=tx_buf[i];
        end
        exec_transaction(OP_QUAD_PAGE_PROGRAM, 24'h0020F0, 8'd16, 2, 0, d_flag, e_flag);
        if (!d_flag||e_flag) begin
            $display("  FAIL: 16-byte Quad PP with tx_valid stalls failed");
            cur_test_errors=cur_test_errors+1;
        end
        check_bus_idle("Test12a_16B_QPP");
        wait_flash_ready(poll_cnt);

        // 12b: 16-byte Quad Read with rx_ready throttling
        exec_transaction(OP_QUAD_READ, 24'h0020F0, 8'd16, 0, 1, d_flag, e_flag);
        if (!d_flag||e_flag) begin
            $display("  FAIL: 16-byte Quad Read with rx_ready throttling failed");
            cur_test_errors=cur_test_errors+1;
        end
        check_bus_idle("Test12b_16B_QR");
        for (i=0;i<16;i=i+1) begin
            if (rx_buf[i]!==exp_buf[i]) begin
                $display("  FAIL: 16-byte Quad Read mismatch at idx %0d: exp=8'h%02h got=8'h%02h",
                         i, exp_buf[i], rx_buf[i]);
                cur_test_errors=cur_test_errors+1;
            end
        end

        // 12c: NOR Flash 1->0 bit programming test (overwrite 8'hA0 with 8'h0F -> 8'hA0 & 8'h0F = 8'h00)
        //      and 8'hA1 with 8'hC3 -> 8'hA1 & 8'hC3 = 8'h81
        do_wren();
        tx_buf[0]=8'h0F;
        tx_buf[1]=8'hC3;
        exec_transaction(OP_PAGE_PROGRAM, 24'h0020F0, 8'd2, 0, 0, d_flag, e_flag);
        if (!d_flag||e_flag) begin
            $display("  FAIL: Consecutive NOR overwrite PP failed");
            cur_test_errors=cur_test_errors+1;
        end
        check_bus_idle("Test12c_NOR_PP");
        wait_flash_ready(poll_cnt);

        // Read back with Normal Read & rx_ready throttling
        exec_transaction(OP_NORMAL_READ, 24'h0020F0, 8'd2, 0, 1, d_flag, e_flag);
        if (!d_flag||e_flag) begin
            $display("  FAIL: Consecutive Normal Read failed");
            cur_test_errors=cur_test_errors+1;
        end
        check_bus_idle("Test12c_Read");
        if (rx_buf[0]!==(8'hA0&8'h0F)) begin
            $display("  FAIL: NOR bit-clear check byte 0 exp 8'h00, got 8'h%02h", rx_buf[0]);
            cur_test_errors=cur_test_errors+1;
        end
        if (rx_buf[1]!==(8'hA1&8'hC3)) begin
            $display("  FAIL: NOR bit-clear check byte 1 exp 8'h%02h, got 8'h%02h",
                     (8'hA1&8'hC3), rx_buf[1]);
            cur_test_errors=cur_test_errors+1;
        end
        end_test(12);

        // ---------------------------------------------------------------------
        // Final Summary Report
        // ---------------------------------------------------------------------
        $display("================================================================");
        $display("VERIFICATION SUMMARY");
        $display("  Total tests       : %0d", total_tests);
        $display("  Passed tests      : %0d", passed_tests);
        $display("  Failed tests      : %0d", failed_tests);
        $display("  Contention errors : %0d", contention_errors);
        if ((failed_tests==0)&&(passed_tests==total_tests)&&(contention_errors==0)) begin
            $display("  FINAL RESULT      : PASS");
        end else begin
            $display("  FINAL RESULT      : FAIL");
        end
        $display("================================================================");

        #100;
        $finish;
    end

endmodule
