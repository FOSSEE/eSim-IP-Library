//============================================================================
// pcie_ep_lite_regctrl_tb.v — verifies regctrl wrapper in Icarus
//============================================================================
`timescale 1ns/1ps

module pcie_ep_lite_regctrl_tb;

    reg         clk;
    reg         rst_n;
    reg         cs;
    reg         we;
    reg         re;
    reg  [2:0]  addr;
    reg  [31:0] wdata;
    wire [31:0] rdata;

    pcie_ep_lite_regctrl dut (
        .clk(clk), .rst_n(rst_n),
        .cs(cs), .we(we), .re(re), .addr(addr),
        .wdata(wdata), .rdata(rdata)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("pcie_ep_lite_regctrl_tb.vcd");
        $dumpvars(0, pcie_ep_lite_regctrl_tb);
    end

    // ---- register access tasks ----
    task reg_write(input [2:0] a, input [31:0] d);
        begin
            @(posedge clk);
            cs    <= 1'b1;
            we    <= 1'b1;
            re    <= 1'b0;
            addr  <= a;
            wdata <= d;
            @(posedge clk);
            cs    <= 1'b0;
            we    <= 1'b0;
        end
    endtask

    task reg_read(input [2:0] a, output [31:0] d);
        begin
            @(posedge clk);
            cs   <= 1'b1;
            we   <= 1'b0;
            re   <= 1'b1;
            addr <= a;
            @(posedge clk);
            d    = rdata;
            cs   <= 1'b0;
            re   <= 1'b0;
        end
    endtask

    task wait_done;
        reg [31:0] st;
        integer i;
        begin
            st = 32'h0;
            for (i = 0; i < 400; i = i + 1) begin
                reg_read(3'd4, st);
                if (st[1]) i = 400;
                else repeat(2) @(posedge clk);
            end
        end
    endtask

    task do_op(input [1:0] op,
               input [31:0] a_or_off,
               input [31:0] wd,
               output [31:0] rd);
        reg [31:0] cmd_word;
        begin
            // CMD[1:0] = op, CMD[7:2] = cfg word offset (only used for config ops)
            cmd_word = {24'h0, a_or_off[7:2], 2'b00} | {30'h0, op};
            reg_write(3'd1, cmd_word);
            reg_write(3'd2, a_or_off);
            reg_write(3'd3, wd);
            reg_write(3'd0, 32'h0000_0001);   // start
            wait_done;
            reg_read (3'd5, rd);
        end
    endtask

    integer errors = 0;
    task check(input [31:0] exp, input [31:0] got, input [127:0] label);
        begin
            if (exp === got) $display("PASS  %0s  got=%h", label, got);
            else begin
                $display("FAIL  %0s  exp=%h got=%h", label, exp, got);
                errors = errors + 1;
            end
        end
    endtask

    reg [31:0] rd;

    initial begin
        rst_n = 1'b0;
        cs = 1'b0; we = 1'b0; re = 1'b0;
        addr = 3'h0; wdata = 32'h0;

        repeat(4) @(posedge clk);
        rst_n = 1'b1;
        repeat(4) @(posedge clk);

        $display("\n=== Test 1: Config Read Vendor/Device ID ===");
        do_op(2'd0, 32'h0, 32'h0, rd);
        check(32'h5678_1234, rd, "CfgRd 0x00");

        $display("\n=== Test 2: Config Write BAR0 = 0x4000_0000 ===");
        do_op(2'd1, 32'h10, 32'h4000_0000, rd);

        $display("\n=== Test 3: Config Read BAR0 back ===");
        do_op(2'd0, 32'h10, 32'h0, rd);
        check(32'h4000_0000, rd, "CfgRd 0x10");

        $display("\n=== Test 4: Enable MSE ===");
        do_op(2'd1, 32'h04, 32'h0000_0002, rd);

        $display("\n=== Test 5: Memory Write then Read ===");
        do_op(2'd3, 32'h4000_0020, 32'hCAFE_F00D, rd);
        do_op(2'd2, 32'h4000_0020, 32'h0, rd);
        check(32'hCAFE_F00D, rd, "Mem Wr then Rd");

        $display("\n=== Test 6: Runtime Vendor ID override ===");
        do_op(2'd1, 32'h40, 32'h0000_ABCD, rd);
        do_op(2'd0, 32'h00, 32'h0, rd);
        check(32'h5678_ABCD, rd, "VID override active");

        $display("\n=== Test 7: Clear override, back to default ===");
        do_op(2'd1, 32'h40, 32'h0000_0000, rd);
        do_op(2'd0, 32'h00, 32'h0, rd);
        check(32'h5678_1234, rd, "VID back to default");

        $display("");
        if (errors == 0) $display("*** REGCTRL WRAPPER PASS ***\n");
        else             $display("*** REGCTRL WRAPPER FAIL — %0d ***\n", errors);

        $finish;
    end

    initial begin
        #2_000_000;
        $display("WATCHDOG TIMEOUT");
        $finish;
    end

endmodule