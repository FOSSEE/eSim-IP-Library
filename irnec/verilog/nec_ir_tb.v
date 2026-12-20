//==============================================================
// File    : nec_ir_tb.v
// Module  : nec_ir_tb
// Purpose : Self-checking testbench for nec_ir_top (1 MHz clk)
//==============================================================
`timescale 1ns/1ps
module nec_ir_tb;
    reg        clk = 0, rst = 1, start = 0, repeat_req = 0;
    reg  [7:0] tx_addr = 0, tx_cmd = 0;
    wire       ir_out, tx_busy, tx_done;
    wire [7:0] rx_addr, rx_cmd;
    wire       rx_valid, rx_repeat, rx_error;

    integer errors = 0;
    reg got_valid, got_rpt;

    nec_ir_top dut (
        .clk(clk), .rst(rst), .start(start), .repeat_req(repeat_req),
        .tx_addr(tx_addr), .tx_cmd(tx_cmd),
        .ir_out(ir_out), .tx_busy(tx_busy), .tx_done(tx_done),
        .rx_addr(rx_addr), .rx_cmd(rx_cmd),
        .rx_valid(rx_valid), .rx_repeat(rx_repeat), .rx_error(rx_error)
    );

    always #500 clk = ~clk;                 // 1 MHz

    // catch 1-clk result pulses
    always @(posedge clk) begin
        if (rx_valid)  got_valid <= 1'b1;
        if (rx_repeat) got_rpt   <= 1'b1;
        if (rx_error)  errors = errors + 1;
    end

    task send_frame(input [7:0] a, input [7:0] c);
        begin
            got_valid = 0;
            @(negedge clk); tx_addr = a; tx_cmd = c; start = 1;
            @(negedge clk); start = 0;
            @(posedge tx_done);
            repeat (20) @(posedge clk);
            if (got_valid && rx_addr == a && rx_cmd == c)
                $display("PASS: addr=%h cmd=%h received", rx_addr, rx_cmd);
            else begin
                $display("FAIL: sent %h/%h got %h/%h valid=%b", a, c, rx_addr, rx_cmd, got_valid);
                errors = errors + 1;
            end
        end
    endtask

    task send_repeat;
        begin
            got_rpt = 0;
            @(negedge clk); repeat_req = 1;
            @(negedge clk); repeat_req = 0;
            @(posedge tx_done);
            repeat (20) @(posedge clk);
            if (got_rpt) $display("PASS: repeat code received");
            else begin $display("FAIL: repeat code not detected"); errors = errors + 1; end
        end
    endtask

    initial begin
        $dumpfile("nec_ir_tb.vcd");
        $dumpvars(0, nec_ir_tb);
        got_valid = 0; got_rpt = 0;
        repeat (10) @(posedge clk);
        rst = 0;
        repeat (10) @(posedge clk);

        send_frame(8'h00, 8'h45);
        send_frame(8'h1F, 8'hE2);
        send_frame(8'hA5, 8'h5A);
        send_repeat;
        send_frame(8'hFF, 8'h00);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("TESTS FAILED: %0d error(s)", errors);
        $finish;
    end
endmodule
