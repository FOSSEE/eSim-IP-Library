`timescale 1ns/1ps
// Randomized self-checking testbench: DUT vs. behavioural reference model
module tb_rpn_random;
    parameter W     = 16;
    parameter DEPTH = 8;
    parameter AW    = 3;
    parameter N     = 5000;

    localparam OP_NOP = 4'd0, OP_PUSH = 4'd1, OP_ADD = 4'd2, OP_SUB = 4'd3,
               OP_MUL = 4'd4, OP_DUP  = 4'd5, OP_SWAP = 4'd6, OP_DROP = 4'd7,
               OP_CLEAR = 4'd8;

    reg clk = 0, rst = 1, start = 0;
    reg [3:0] op = 0;
    reg signed [W-1:0] data_in = 0;
    wire signed [W-1:0] tos, nos;
    wire [AW:0] count;
    wire done, err_overflow, err_underflow, err_arith;

    rpn_stack_calc #(.WIDTH(W), .DEPTH(DEPTH), .AW(AW)) dut (
        .clk(clk), .rst(rst), .start(start), .op(op), .data_in(data_in),
        .tos(tos), .nos(nos), .count(count), .done(done),
        .err_overflow(err_overflow), .err_underflow(err_underflow),
        .err_arith(err_arith)
    );

    always #5 clk = ~clk;

    // ---------------- reference model ----------------
    reg signed [W-1:0]   rs [0:DEPTH-1];
    integer              rc;
    reg signed [W-1:0]   ra, rb;
    reg signed [2*W-1:0] rf;

    task ref_step(input [3:0] o, input signed [W-1:0] d);
        begin
            case (o)
                OP_PUSH:  if (rc < DEPTH) begin rs[rc] = d; rc = rc + 1; end
                OP_ADD, OP_SUB, OP_MUL:
                    if (rc >= 2) begin
                        ra = rs[rc-2]; rb = rs[rc-1];
                        if      (o == OP_ADD) rf = ra + rb;
                        else if (o == OP_SUB) rf = ra - rb;
                        else                  rf = ra * rb;
                        rs[rc-2] = rf[W-1:0];
                        rc = rc - 1;
                    end
                OP_DUP:   if (rc > 0 && rc < DEPTH) begin rs[rc] = rs[rc-1]; rc = rc + 1; end
                OP_SWAP:  if (rc >= 2) begin ra = rs[rc-1]; rs[rc-1] = rs[rc-2]; rs[rc-2] = ra; end
                OP_DROP:  if (rc > 0) rc = rc - 1;
                OP_CLEAR: rc = 0;
                default: ;
            endcase
        end
    endtask

    // ---------------- stimulus / checking ----------------
    integer errors = 0;
    integer i;
    reg [3:0] rop;
    reg signed [W-1:0] rdat;
    reg signed [W-1:0] exp_tos;

    task apply(input [3:0] o, input signed [W-1:0] d);
        begin
            @(negedge clk); op = o; data_in = d; start = 1;
            @(negedge clk); start = 0;
        end
    endtask

    initial begin
        rc = 0;
        #22 rst = 0;

        for (i = 0; i < N; i = i + 1) begin
            rop = {$random} % 9;
            if (i % 3 == 0) rdat = $random;                 // full range
            else            rdat = ($random % 200) - 100;   // small values
            apply(rop, rdat);
            ref_step(rop, rdat);

            exp_tos = (rc >= 1) ? rs[rc-1] : {W{1'b0}};
            if (count !== rc || tos !== exp_tos) begin
                errors = errors + 1;
                if (errors < 10)
                    $display("MISMATCH i=%0d op=%0d d=%0d : count=%0d(exp %0d) tos=%0d(exp %0d)",
                              i, rop, rdat, count, rc, tos, exp_tos);
            end
        end

        if (errors == 0) $display("RANDOM TEST PASSED (%0d operations)", N);
        else             $display("RANDOM TEST FAILED: %0d mismatches", errors);
        $finish;
    end
endmodule
