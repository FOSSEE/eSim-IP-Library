`timescale 1ns/1ps

module tb_ldpc_codec;
    reg         clk = 0, rst = 1;
    reg         mode = 0, start = 0, data_valid = 0;
    reg  [7:0]  data_in = 0;
    wire [7:0]  data_out;
    wire        data_out_valid, done;

    ldpc_codec_esim dut (
        .clk(clk), .rst(rst), .mode(mode), .start(start),
        .data_in(data_in), .data_valid(data_valid),
        .data_out(data_out), .data_out_valid(data_out_valid), .done(done)
    );
    always #5 clk = ~clk;

    //------------------------------------------
    // Run one transaction. Returns the blocks.
    //------------------------------------------
    task run;
        input         m;
        input  [7:0]  in0, in1, in2, in3;
        input integer n_out;
        output [7:0]  o0, o1, o2, o3;
        integer idx;
        begin
            mode = m; @(negedge clk);
            start = 1; @(negedge clk);
            start = 0;

            // feed blocks (count depends on mode)
            data_valid = 1;
            data_in    = in0; @(negedge clk);
            data_in    = in1; @(negedge clk);
            if (m == 1) begin            // decode needs 4 blocks
                data_in = in2; @(negedge clk);
                data_in = in3; @(negedge clk);
            end
            data_valid = 0;

            // collect
            idx = 0;
            while (!done && idx < 4) begin
                @(negedge clk);
                if (data_out_valid) begin
                    case (idx)
                        0: o0 = data_out;
                        1: o1 = data_out;
                        2: o2 = data_out;
                        3: o3 = data_out;
                    endcase
                    idx = idx + 1;
                end
            end
            @(negedge clk);
        end
    endtask

    //------------------------------------------
    reg [7:0] c0, c1, c2, c3, u0, u1, tmp0, tmp1, tmp2, tmp3;
    integer   errors, m, b;
    reg [7:0] mi0, mi1;
    reg [31:0] cw;

    initial begin
        $dumpfile("tb_ldpc_codec.vcd");
        $dumpvars(0, tb_ldpc_codec);

        rst = 1; repeat (2) @(negedge clk); rst = 0;
        errors = 0;

        // --- Test 1: encode {5A, 3C} -> {5A, 3C, 11, FF} ---
        run(0, 8'h5A, 8'h3C, 8'h00, 8'h00, 4, c0, c1, c2, c3);
        if ({c0,c1,c2,c3} !== 32'h5A3C11FF) begin
            $display("T1 FAIL: got %02h %02h %02h %02h", c0, c1, c2, c3);
            errors = errors + 1;
        end else
            $display("T1 ok  : encode %02h %02h %02h %02h", c0, c1, c2, c3);

        // --- Test 2: decode clean -> {5A, 3C} ---
        run(1, 8'h5A, 8'h3C, 8'h11, 8'hFF, 2, u0, u1, tmp2, tmp3);
        if ({u0,u1} !== 16'h5A3C) begin
            $display("T2 FAIL: got %02h %02h", u0, u1);
            errors = errors + 1;
        end else
            $display("T2 ok  : decode clean -> %02h %02h", u0, u1);

        // --- Test 3: decode with 1 info-bit error (bit 2 of block 0) ---
        run(1, 8'h5E, 8'h3C, 8'h11, 8'hFF, 2, u0, u1, tmp2, tmp3);
        if ({u0,u1} !== 16'h5A3C) begin
            $display("T3 FAIL: got %02h %02h", u0, u1);
            errors = errors + 1;
        end else
            $display("T3 ok  : decode corrected -> %02h %02h", u0, u1);

        // --- Test 4: every single-bit error (all 32 positions), several messages ---
        for (m = 0; m < 4; m = m + 1) begin
            case (m)
                0: begin mi0 = 8'h00; mi1 = 8'h00; end
                1: begin mi0 = 8'hFF; mi1 = 8'hFF; end
                2: begin mi0 = 8'hA5; mi1 = 8'h0F; end
                3: begin mi0 = 8'h81; mi1 = 8'h7E; end
            endcase
            run(0, mi0, mi1, 8'h00, 8'h00, 4, c0, c1, c2, c3);
            for (b = 0; b < 32; b = b + 1) begin
                cw = {c3, c2, c1, c0} ^ (32'd1 << b);
                run(1, cw[7:0], cw[15:8], cw[23:16], cw[31:24], 2, u0, u1, tmp2, tmp3);
                if ({u0,u1} !== {mi0,mi1}) begin
                    $display("T4 FAIL: msg %02h%02h err bit %0d -> got %02h%02h", mi0, mi1, b, u0, u1);
                    errors = errors + 1;
                end
            end
        end
        if (errors == 0) $display("T4 ok  : all 1-bit errors corrected (128 cases)");

        if (errors == 0) $display("*** PASS ***");
        else             $display("*** FAIL (%0d) ***", errors);
        $finish;
    end

    initial begin #20000000; $display("TIMEOUT"); $finish; end
endmodule