//=====================================================================
// Self-checking stress testbench for serialized softmax_gelu_unit
//   Protocol: 4 consecutive in_we writes (x0,x1,x2,x3),
//             then 4 consecutive out_valid reads (y0,y1,y2,y3)
//=====================================================================
`timescale 1ns / 1ps

module softmax_gelu_unit_tb;

    localparam N  = 4;
    localparam DW = 16;

    reg clk, rst_n;
    reg        mode, in_we;
    reg  [15:0] x_in;
    wire [15:0] y_out;
    wire        out_valid, busy, done;

    // Internal 64-bit vectors — every reference/check helper uses these
    reg  [63:0] x_flat;         // kept for documentation (unused)
    reg  [63:0] y_flat;         // filled by run_op from serial out

    //-----------------------------------------------------------------
    // DUT (serialized interface)
    //-----------------------------------------------------------------
    softmax_gelu_unit dut (
        .clk(clk), .rst_n(rst_n),
        .mode(mode), .in_we(in_we), .x_in(x_in),
        .y_out(y_out), .out_valid(out_valid),
        .busy(busy), .done(done)
    );

    //-----------------------------------------------------------------
    // Clock
    //-----------------------------------------------------------------
    initial clk = 0;
    always #5 clk = ~clk;

    //-----------------------------------------------------------------
    // Q4.12 helpers
    //-----------------------------------------------------------------
    function [15:0] to_q;
        input real r;
        real s;
        begin
            s = r * 4096.0;
            if      (s >  32767.0) to_q = 16'sd32767;
            else if (s < -32768.0) to_q = 16'sh8000;
            else                   to_q = $rtoi(s);
        end
    endfunction

    function real from_q;
        input [15:0] q;
        begin
            from_q = $itor($signed(q)) / 4096.0;
        end
    endfunction

    //-----------------------------------------------------------------
    // Pass/fail counters
    //-----------------------------------------------------------------
    integer pass_cnt = 0;
    integer fail_cnt = 0;
    integer tc_id    = 0;

    //-----------------------------------------------------------------
    // Reset  (in_we / x_in now instead of start)
    //-----------------------------------------------------------------
    task do_reset;
        begin
            rst_n  = 0;
            in_we  = 0;
            mode   = 0;
            x_in   = 0;
            x_flat = 0;
            y_flat = 0;
            repeat (4) @(posedge clk);
            rst_n = 1;
            @(posedge clk);
        end
    endtask

    //-----------------------------------------------------------------
    // Serialized driver
    //   1) wait for idle
    //   2) 4 × in_we writes with x_in = x0..x3
    //   3) capture 4 × out_valid reads into y_flat
    //-----------------------------------------------------------------
    task run_op;
        input        md;
        input [63:0] xv;
        integer i, wd;
        begin
            // --- wait until idle ------------------------------------
            wd = 0;
            while (busy) begin
                @(posedge clk);
                wd = wd + 1;
                if (wd > 100) begin
                    $display("!! WATCHDOG: wait-idle");
                    disable run_op;
                end
            end

            // --- 4 serialized writes --------------------------------
            mode = md;
            for (i = 0; i < 4; i = i + 1) begin
                @(posedge clk); #1;
                in_we = 1'b1;
                x_in  = xv[i*16 +: 16];
            end
            @(posedge clk); #1;
            in_we = 1'b0;
            x_in  = 16'd0;

            // --- 4 serialized reads ---------------------------------
            i  = 0;
            wd = 0;
            while (i < 4) begin
                @(posedge clk); #1;
                if (out_valid) begin
                    y_flat[i*16 +: 16] = y_out;
                    i = i + 1;
                end
                wd = wd + 1;
                if (wd > 100) begin
                    $display("!! WATCHDOG: read-out (i=%0d)", i);
                    disable run_op;
                end
            end
        end
    endtask

    //-----------------------------------------------------------------
    // Compare one element  (`ref` -> `ref_val` to avoid SV keyword)
    //-----------------------------------------------------------------
    task check_elem;
        input integer idx;
        input real    ref_val;
        input real    tol_abs;
        input real    tol_rel;
        real yv, err;
        begin
            yv  = from_q(y_flat[idx*DW +: DW]);
            err = (yv > ref_val) ? (yv - ref_val) : (ref_val - yv);
            if (err > (tol_abs + tol_rel*(ref_val < 0 ? -ref_val : ref_val))) begin
                $display("  FAIL elem%0d: got %f  ref %f  err %f",
                         idx, yv, ref_val, err);
                fail_cnt = fail_cnt + 1;
            end else
                pass_cnt = pass_cnt + 1;
        end
    endtask

    //-----------------------------------------------------------------
    // Softmax reference model (real)
    //-----------------------------------------------------------------
    real sm_ref [0:N-1];
    task compute_softmax_ref;
        input [63:0] xv;
        real xv_r [0:N-1];
        real mx, exsum;
        integer i;
        begin
            mx = -1.0e30;
            for (i = 0; i < N; i = i + 1) begin
                xv_r[i] = from_q(xv[i*DW +: DW]);
                if (xv_r[i] > mx) mx = xv_r[i];
            end
            exsum = 0.0;
            for (i = 0; i < N; i = i + 1) begin
                sm_ref[i] = $exp(xv_r[i] - mx);
                exsum = exsum + sm_ref[i];
            end
            for (i = 0; i < N; i = i + 1)
                sm_ref[i] = sm_ref[i] / exsum;
        end
    endtask

    //-----------------------------------------------------------------
    // GELU reference model (real)
    //-----------------------------------------------------------------
    real gl_ref [0:N-1];
    task compute_gelu_ref;
        input [63:0] xv;
        real xv_r;
        integer i;
        begin
            for (i = 0; i < N; i = i + 1) begin
                xv_r = from_q(xv[i*DW +: DW]);
                gl_ref[i] = xv_r / (1.0 + $exp(-1.702 * xv_r));
            end
        end
    endtask

    //-----------------------------------------------------------------
    // Directed tests
    //-----------------------------------------------------------------
    task test_softmax_directed;
        input [63:0] xv;
        input [8*32-1:0] name;
        integer i;
        begin
            tc_id = tc_id + 1;
            $display("[T%0d] Softmax  %0s  x = %f %f %f %f", tc_id, name,
                     from_q(xv[ 0+:DW]), from_q(xv[16+:DW]),
                     from_q(xv[32+:DW]), from_q(xv[48+:DW]));
            compute_softmax_ref(xv);
            run_op(1'b0, xv);
            for (i = 0; i < N; i = i + 1)
                check_elem(i, sm_ref[i], 0.005, 0.02);
        end
    endtask

    task test_gelu_directed;
        input [63:0] xv;
        input [8*32-1:0] name;
        integer i;
        begin
            tc_id = tc_id + 1;
            $display("[T%0d] GELU     %0s  x = %f %f %f %f", tc_id, name,
                     from_q(xv[ 0+:DW]), from_q(xv[16+:DW]),
                     from_q(xv[32+:DW]), from_q(xv[48+:DW]));
            compute_gelu_ref(xv);
            run_op(1'b1, xv);
            for (i = 0; i < N; i = i + 1)
                check_elem(i, gl_ref[i], 0.03, 0.02);
        end
    endtask

    //-----------------------------------------------------------------
    // Random stress
    //-----------------------------------------------------------------
    integer r, lo, hi;
    reg [63:0] rand_vec;
    integer i;

    task test_random_softmax;
        input integer count;
        begin
            for (r = 0; r < count; r = r + 1) begin
                for (i = 0; i < N; i = i + 1) begin
                    lo = -30720; hi = 30720;
                    rand_vec[i*DW +: DW] = lo + ({$random} % (hi-lo+1));
                end
                compute_softmax_ref(rand_vec);
                run_op(1'b0, rand_vec);
                for (i = 0; i < N; i = i + 1)
                    check_elem(i, sm_ref[i], 0.005, 0.02);
            end
        end
    endtask

    task test_random_gelu;
        input integer count;
        begin
            for (r = 0; r < count; r = r + 1) begin
                for (i = 0; i < N; i = i + 1) begin
                    lo = -24576; hi = 24576;
                    rand_vec[i*DW +: DW] = lo + ({$random} % (hi-lo+1));
                end
                compute_gelu_ref(rand_vec);
                run_op(1'b1, rand_vec);
                for (i = 0; i < N; i = i + 1)
                    check_elem(i, gl_ref[i], 0.03, 0.02);
            end
        end
    endtask

    //-----------------------------------------------------------------
    // Extreme / edge case tests
    //-----------------------------------------------------------------
    task test_extremes;
        begin
            test_gelu_directed({16'd0, 16'd0, 16'd0, 16'd0}, "all-zero");
            test_softmax_directed({16'sd4096, 16'sd4096, 16'sd4096, 16'sd4096}, "all-one");
            test_softmax_directed({16'sd32767, 16'sd32767, 16'sd32767, 16'sd32767}, "all-max");
            test_softmax_directed({-16'sd32768, -16'sd32768, -16'sd32768, -16'sd32768}, "all-min");
            test_softmax_directed({16'sd32767, 16'sd0, -16'sd32768, 16'sd16384}, "wide-spread");
            test_gelu_directed({16'sd32767, -16'sd32768, 16'sd0, 16'sd4096}, "gelu-extremes");
            test_gelu_directed({16'sd205, 16'sd410, 16'sd819, 16'sd1229}, "gelu-small");
        end
    endtask

    //-----------------------------------------------------------------
    // Main sequence
    //-----------------------------------------------------------------
    initial begin
        $display("");
        $display("=================================================");
        $display(" Softmax/GELU serialized TB  (N=%0d, DW=%0d)", N, DW);
        $display("=================================================");
        do_reset();

        test_softmax_directed({16'sd8192, 16'sd4096, 16'sd0, -16'sd4096}, "asc");
        test_softmax_directed({16'sd4096, 16'sd8192, -16'sd2048, 16'sd0},  "mixed");
        test_softmax_directed({16'sd0, 16'sd0, 16'sd0, 16'sd0}, "zero");

        test_gelu_directed({16'sd0,    16'sd4096, -16'sd4096, 16'sd8192},  "gelu-basic");
        test_gelu_directed({-16'sd4096,-16'sd8192,-16'sd12288,-16'sd16384},"gelu-neg");
        test_gelu_directed({16'sd4096, 16'sd8192, 16'sd12288, 16'sd16384}, "gelu-pos");

        test_extremes();

        $display("-------------------------------------------------");
        $display(" Random softmax stress (500 vectors)");
        test_random_softmax(500);
        $display(" Random GELU    stress (500 vectors)");
        test_random_gelu(500);

        $display("=================================================");
        $display(" RESULTS:  %0d passed, %0d failed  (%0d checks)",
                 pass_cnt, fail_cnt, pass_cnt + fail_cnt);
        if (fail_cnt == 0)
            $display("  *** ALL TESTS PASSED ***");
        else
            $display("  *** FAILURES DETECTED ***");
        $display("=================================================");
        $finish;
    end

    // Safety timeout (serial protocol → longer than parallel)
    initial begin
        #20_000_000;
        $display("!! GLOBAL TIMEOUT");
        $finish;
    end

endmodule