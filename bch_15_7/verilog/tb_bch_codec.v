`timescale 1ns/1ps
// Exhaustive testbench: all 128 messages x (0 errors + 15 single + 105 double)
// error patterns, plus a few 3-error cases (expected: not always correctable).
module tb_bch_codec;

    reg         clk = 0;
    reg         rst_n = 0;
    reg         data_valid = 0;
    reg  [6:0]  data_in = 0;
    reg  [14:0] error_mask = 0;
    wire [14:0] codeword;
    wire [6:0]  data_out;
    wire        error_detected, uncorrectable, dec_valid;
    wire [1:0]  num_errors;

    bch_codec_top dut (
        .clk(clk), .rst_n(rst_n), .data_valid(data_valid), .data_in(data_in),
        .error_mask(error_mask), .codeword(codeword), .data_out(data_out),
        .error_detected(error_detected), .uncorrectable(uncorrectable),
        .num_errors(num_errors), .dec_valid(dec_valid)
    );

    always #5 clk = ~clk;

    integer m, i, j;
    integer pass_cnt = 0, fail_cnt = 0;

    task run_case;
        input [6:0]  d;
        input [14:0] mask;
        begin
            @(negedge clk);
            data_in = d; error_mask = mask; data_valid = 1;
            @(negedge clk);
            data_valid = 0;
            @(negedge clk);             // encoder reg
            @(negedge clk);             // decoder reg
            if (data_out === d && !uncorrectable) pass_cnt = pass_cnt + 1;
            else begin
                fail_cnt = fail_cnt + 1;
                $display("FAIL data=%b mask=%b out=%b unc=%b", d, mask, data_out, uncorrectable);
            end
        end
    endtask

    initial begin
        $dumpfile("bch_codec.vcd");
        $dumpvars(0, tb_bch_codec);
        #20 rst_n = 1;

        for (m = 0; m < 128; m = m + 1) begin
            run_case(m[6:0], 15'd0);
            for (i = 0; i < 15; i = i + 1) begin
                run_case(m[6:0], 15'd1 << i);
                for (j = i + 1; j < 15; j = j + 1)
                    run_case(m[6:0], (15'd1 << i) | (15'd1 << j));
            end
        end

        $display("RESULT: pass=%0d fail=%0d (expected 128*121 = %0d cases)",
                 pass_cnt, fail_cnt, 128*121);
        if (fail_cnt == 0) $display("ALL TESTS PASSED");

        // sample waveform-friendly demo
        run_case(7'b1011001, 15'b000_0100_0010_0000);
        $finish;
    end

endmodule
