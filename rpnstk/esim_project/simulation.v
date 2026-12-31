`timescale 1ns/1ps
// Testbench for rpn_stack_calc (same checks as tb_rpn_stack_calc.v)
module tb_rpn_stack_calc;
    localparam OP_PUSH  = 4'd1, OP_ADD = 4'd2, OP_SUB  = 4'd3, OP_MUL   = 4'd4,
               OP_DUP   = 4'd5, OP_SWAP = 4'd6, OP_DROP = 4'd7, OP_CLEAR = 4'd8;

    reg clk = 0, rst = 1, start = 0;
    reg [3:0] op = 0;
    reg [15:0] data_in = 0;
    wire [15:0] tos, nos;
    wire [3:0] count;
    wire done, err_overflow, err_underflow, err_arith;

    rpn_stack_calc dut (
        .clk(clk), .rst(rst), .start(start), .op(op), .data_in(data_in),
        .tos(tos), .nos(nos), .count(count), .done(done),
        .err_overflow(err_overflow), .err_underflow(err_underflow),
        .err_arith(err_arith)
    );

    always #5 clk = ~clk;

    integer errors = 0;
    integer i;

    task apply(input [3:0] o, input [15:0] d);
        begin
            @(negedge clk); op = o; data_in = d; start = 1;
            @(negedge clk); start = 0;
        end
    endtask

    task check(input [15:0] exp_tos, input [3:0] exp_count);
        begin
            if (tos !== exp_tos || count !== exp_count) begin
                errors = errors + 1;
                $display("FAIL t=%0t: tos=%0d (exp %0d) count=%0d (exp %0d)",
                          $time, tos, exp_tos, count, exp_count);
            end else
                $display("PASS t=%0t: tos=%0d count=%0d", $time, tos, count);
        end
    endtask

    initial begin
        $dumpfile("rpn_ng.vcd");
        $dumpvars(0, tb_rpn_stack_calc);

        #22 rst = 0;

        apply(OP_PUSH, 16'd3);
        apply(OP_PUSH, 16'd4);
        apply(OP_ADD, 16'd0);   check(16'd7, 4'd1);
        apply(OP_PUSH, 16'd5);
        apply(OP_MUL, 16'd0);   check(16'd35, 4'd1);

        apply(OP_PUSH, 16'd10);
        apply(OP_PUSH, 16'd3);
        apply(OP_SUB, 16'd0);   check(16'd7, 4'd2);

        apply(OP_SWAP, 16'd0);  check(16'd35, 4'd2);
        apply(OP_DUP, 16'd0);   check(16'd35, 4'd3);

        apply(OP_DROP, 16'd0);  check(16'd35, 4'd2);
        apply(OP_CLEAR, 16'd0); check(16'd0, 4'd0);

        apply(OP_ADD, 16'd0);
        if (!err_underflow) begin errors = errors + 1; $display("FAIL: underflow flag"); end
        else $display("PASS: underflow flagged");

        for (i = 0; i < 8; i = i + 1) apply(OP_PUSH, i);
        apply(OP_PUSH, 16'd99);
        if (!err_overflow) begin errors = errors + 1; $display("FAIL: overflow flag"); end
        else $display("PASS: overflow flagged");

        apply(OP_CLEAR, 16'd0);
        apply(OP_PUSH, 16'd30000);
        apply(OP_PUSH, 16'd30000);
        apply(OP_ADD, 16'd0);
        if (!err_arith) begin errors = errors + 1; $display("FAIL: arith flag"); end
        else $display("PASS: arith overflow flagged");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule